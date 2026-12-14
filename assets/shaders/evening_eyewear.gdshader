shader_type canvas_item;
render_mode unshaded;

// Coordinates are in the artist's 512 x 768 portrait, irrespective of the
// imported image resolution. Both paint and contact shadow use one eye line.
uniform vec3 dye;
uniform int weave = 0;
uniform int outerwear = 0;
uniform bool wearing = false;
uniform vec4 eyes = vec4(190.0,272.0,236.0,257.0);
uniform vec2 offset_px;
uniform vec4 rim : source_color;
uniform vec4 lens : source_color;
uniform vec3 profile; // lens height, corner exponent, rim thickness
uniform bool metal;

float cover(float d, float softness) {
	return 1.0 - smoothstep(-softness,softness,d);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 v = b-a;
	return length((p-a) - v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}

// A slightly narrower far lens, swept outer corners and a flatter brow.
// The radius at the inner edge leaves room for the saddle on the nose.
float bevel(vec2 q, vec2 radius) {
	q.y += q.x*0.058;
	q.x *= 1.0+0.085*q.y/radius.y;
	vec2 u = pow(abs(q/radius),vec2(profile.y));
	return (pow(u.x+u.y,1.0/profile.y)-1.0)*radius.y;
}

float saddle(vec2 p) {
	// The nearer lens is wider. Move the apex toward the far lens.
	float x = min(5.1,abs(p.x+1.0));
	return length(vec2(abs(p.x+1.0)-x, (p.y+6.15-0.122*x*x)*0.81));
}

vec3 finish_glasses(vec3 skin, vec2 p, vec2 ear, float aa) {
	bool sun = lens.a > 0.5;
	float side = p.x < 0.0 ? -1.0 : 1.0;
	float near = step(0.0,p.x);
	float width = 18.8+2.0*near+(sun ? 1.56 : 0.0);
	vec2 radius = vec2(width,profile.x);
	float center = sun ? 25.85 : 24.1;
	vec2 q = vec2(abs(p.x)-center,p.y-(sun ? 1.0 : 0.0));
	float d = bevel(q,radius);
	float top = smoothstep(-profile.x*0.66,profile.x*0.7,-q.y);
	float thick = profile.z*mix(metal ? 0.82 : 0.64,1.04,top);
	float bridge = saddle(p);
	float bridge_width = metal ? 0.68 : 1.04;
	// Solve the outer edge at hinge height for each lens. The hinge sits
	// just beyond the glass, the temple disappears under the sideburn.
	float hinge_y = -6.2 + width*0.058 - (sun ? 1.0 : 0.0);
	float r = pow(1.0-pow(abs(hinge_y)/radius.y,profile.y),1.0/profile.y);
	vec2 joint = vec2(center+width*r/(1.0+0.085*hinge_y/radius.y)+0.48,-6.2);
	vec2 tip = near > 0.0 ? ear : joint+vec2(2.35,0.6);
	vec2 outward = vec2(abs(p.x),p.y);
	float arm = segment(outward,joint,tip);
	float sideburn = smoothstep(0.08,0.28,skin.r);
	float temple = mix(1.0,sideburn,smoothstep(joint.x+1.0,ear.x-6.0,p.x));
	if (near < 0.5) temple *= 0.75-0.58*smoothstep(joint.x,tip.x,-p.x);
	float arm_width = metal ? 0.62 : 0.98;

	// Diffuse shadow on the cheek, sharper at the hinge and bridge. The
	// glass itself only darkens the skin slightly under the lower edge.
	vec2 drop = vec2(-0.65,2.15);
	float shade = bevel(q-vec2(side*drop.x,drop.y),radius);
	float occlusion = (1.0-smoothstep(0.0,3.6,abs(shade)))*(metal ? 0.16 : 0.25);
	occlusion += 0.29*cover(saddle(p-drop*0.68)-bridge_width,1.6);
	occlusion += 0.21*cover(segment(outward-vec2(drop.x*side,drop.y),joint,tip)-arm_width,2.0)*temple;
	occlusion += 0.19*cover(length((vec2(abs(p.x),p.y)-vec2(4.4,2.4))*vec2(1.0,0.53))-1.8,2.1);
	vec3 color = skin * (1.0-vec3(0.84,1.0,1.04)*min(occlusion,0.55));

	// The two lenses catch the same window at different angles. Reflection
	// rolls off toward the cheeks and leaves the eyes readable.
	vec2 uv = vec2(q.x*side,q.y)/radius;
	float pane = uv.x+0.32*uv.y+0.42+0.18*near;
	float reflection = smoothstep(0.08,0.95,-uv.y);
	float band = (1.0-smoothstep(0.06,0.34,abs(pane)))*reflection;
	float split = 1.0-smoothstep(0.01,0.07,abs(pane-0.22));
	float light = (0.38*reflection+band*0.57+split*reflection*0.28)*(1.0-0.27*near);
	vec3 tint = lens.rgb*(sun ? mix(1.16,0.67,top) : 1.0);
	vec3 glass = mix(color,tint,lens.a)+light*vec3(0.17,0.18,0.205)*(sun ? 1.0 : 0.44);
	// A small reflected strip follows the curved inside of the lens.
	float lip = cover(abs(d+1.75)-0.31,aa+0.20)*smoothstep(0.35,0.94,-uv.y);
	glass += vec3(0.16,0.14,0.12)*lip*(0.58-0.40*uv.x);
	color = mix(color,glass,cover(d,aa));

	// Thin polished rim, deeper acetate brow. A broken glint and changes
	// in value carry the edge instead of a second solid outline.
	float sheen = clamp(0.55-uv.y*0.34-uv.x*0.16,0.0,1.0);
	float glint = smoothstep(0.89,0.99,sheen)+0.49*smoothstep(0.95,1.0,uv.x*0.72+uv.y*0.71);
	vec3 warm = vec3(1.0,0.86,0.67);
	float pigment = dot(skin,vec3(0.32,0.55,0.13));
	float shine = 0.84 + pigment*0.21;
	vec3 paint = rim.rgb*mix(0.50,1.09,sheen)*shine;
	paint += warm*glint*(metal ? 0.28 : 0.09)*shine;
	float bevel_light = cover(abs(d+0.26*thick)-0.16,aa);
	paint += warm*(0.035+0.13*top)*bevel_light;
	float edge = min(abs(d)-thick*0.5,max(bridge-bridge_width,-d));
	float temples = arm-arm_width;
	vec3 arm_paint = rim.rgb*mix(0.88,0.45,smoothstep(joint.x,ear.x,p.x));
	arm_paint += warm*cover(arm-0.23,aa)*0.14;
	color = mix(color,vec3(0.08,0.048,0.043),cover(temples-0.29,aa)*temple*0.66);
	color = mix(color,arm_paint,cover(temples,aa)*temple);
	vec3 saddle_paint = rim.rgb*0.88+warm*0.15*cover(bridge-0.3,aa);
	paint = mix(paint,saddle_paint,smoothstep(0.0,1.0,d-bridge));
	color = mix(color,vec3(0.08,0.048,0.043),0.64*cover(edge-0.35,aa+0.18));
	color = mix(color,paint,cover(edge,aa));
	float pin = length((outward-joint)*vec2(0.82,1.0));
	color = mix(color,rim.rgb*0.80,cover(pin-1.20,aa));
	color += warm*0.39*cover(pin-0.39,aa);
	return color;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (TEXTURE_PIXEL_SIZE.x < 0.01 && dye.r > 0.0 && UV.y > 0.37) {
		float l = dot(c,vec3(0.299,0.587,0.114));
		float mask = (1.0-smoothstep(0.0,0.048,c.r-c.b))
			* (1.0-smoothstep(0.25,0.5,l)) * smoothstep(0.37,0.41,UV.y);
		// Follow the underlying folds, preserving the painted highlights.
		vec3 cloth = dye*l*3.4+c*0.24;
		if (weave != 0) {
			vec2 fabric = UV*vec2(512.0,768.0);
			// A check on the jacket cannot continue across the inner shirt
			// or tie. Interpolate the open front between collar and waist.
			float tucked = smoothstep(390.0,660.0,fabric.y);
			if (outerwear == 1) {
				float left = mix(188.0,153.0,tucked);
				float right = mix(285.0,266.0,smoothstep(376.0,476.0,fabric.y));
				mask *= 1.0-smoothstep(left-8.0,left+9.0,fabric.x)*(1.0-smoothstep(right-8.0,right+8.0,fabric.x));
			} else if (outerwear >= 2) {
				float tie = mix(237.0,217.0,tucked);
				mask *= smoothstep(21.0,35.0,abs(fabric.x-tie));
			}
			fabric.x -= 256.0;
			fabric += vec2(fabric.x*(fabric.y-450.0)*0.00033 + l*13.0, -abs(fabric.x)*0.10-l*16.0);
			vec2 step_px = vec2(weave==1 ? 14.0 : 29.0,weave==5 ? 13.0 : 31.0);
			vec2 seam = abs(fract(fabric/step_px)-0.5)*step_px;
			vec2 yarn = 1.0-smoothstep(vec2(0.26),vec2(1.46),seam);
			if (weave==1) cloth += l*0.88*yarn.x;
			if (weave==2) cloth = cloth*(1.0-yarn.y*0.42)+vec3(1.0,0.89,0.74)*yarn.x*l*1.20;
			if (weave==3) cloth = mix(cloth,l*vec3(3.95,3.65,3.25),smoothstep(-0.095,0.095,cos(fabric.y*0.067)));
			if (weave==4) cloth *= 1.0+0.095*cos((fabric.x+fabric.y)*1.55);
			if (weave==5) cloth += l*1.15*yarn.y;
		}
		c = mix(c,cloth,mask);
	}
	vec2 gap = eyes.zw-eyes.xy;
	mat2 turn = mat2(vec2(gap.x,-gap.y),vec2(gap.y,gap.x)) * (48.0/dot(gap,gap));
	vec2 p = turn * (UV*vec2(512.0,768.0) - (eyes.xy+eyes.zw)*0.5 - offset_px);
	// Avoid drawing a razor-sharp edge on the lower resolution Y1 face.
	// At small UI sizes the output pixel footprint takes precedence.
	float texel = 512.0 * TEXTURE_PIXEL_SIZE.x * (48.0/length(gap));
	float aa = max(0.80*texel,length(dFdx(p))*0.68);
	if (TEXTURE_PIXEL_SIZE.x < 0.01 && wearing && p.x > -57.0 && p.x < 83.0 && abs(p.y)<30.0) {
		c = finish_glasses(c,p,vec2(70.0,-6.0)-turn*offset_px,aa);
	}
	COLOR.rgb = c;
}
