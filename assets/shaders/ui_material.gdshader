shader_type canvas_item;
// Gangnam Ink UI material (DECISIONS 2026-12-01): panels and buttons carry the
// same matte paper stock as the graded backgrounds. Only untextured draws
// (StyleBox fills and borders) receive grain; glyphs, icons and images keep
// their pixels so text contrast does not change.

// Only grain, fibres and mottling vary between interface and physical paper.
uniform float texture_strength : hint_range(0.0, 1.0) = 0.35;
uniform float grain_amount : hint_range(0.0, 0.2) = 0.065;
uniform float fiber_amount : hint_range(0.0, 0.2) = 0.08;
uniform float blotch_amount : hint_range(0.0, 0.2) = 0.022;
uniform float lift : hint_range(0.0, 0.08) = 0.012;
uniform vec4 fiber_tint : source_color = vec4(0.78, 0.74, 0.66, 1.0);

varying vec2 local_pos;
varying vec2 node_seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	local_pos = VERTEX;
	node_seed = floor(MODEL_MATRIX[3].xy * 0.173);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	ivec2 ts = textureSize(TEXTURE, 0);
	vec4 base = tex * COLOR;
	if (ts.x <= 4 && ts.y <= 4) {
		vec2 p = local_pos + node_seed * 37.0;
		float fine = hash(floor(p)) - 0.5;
		float coarse = hash(floor(p * 0.5) + 19.3) - 0.5;
		float blotch = value_noise(p * 0.045) - 0.5;
		// Paper fibre: short horizontal streaks, slightly warm.
		float fiber_a = value_noise(vec2(p.x * 0.11 + p.y * 0.03, p.y * 2.3));
		float fiber_b = value_noise(vec2(p.x * 0.07 - p.y * 0.05, p.y * 1.9 + 41.0));
		float fiber = smoothstep(0.80, 0.97, fiber_a) * 0.7 + smoothstep(0.84, 0.98, fiber_b) * 0.5;
		vec3 rgb = base.rgb;
		float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
		float strength = texture_strength * mix(1.0, 0.55, smoothstep(0.35, 0.9, lum));
		rgb += vec3(fine * 0.6 + coarse * 0.4) * grain_amount * strength;
		rgb += vec3(blotch) * blotch_amount * strength;
		rgb = mix(rgb, rgb + fiber_tint.rgb * 0.18, fiber * fiber_amount * 4.0 * strength);
		rgb += vec3(lift);
		base.rgb = clamp(rgb, vec3(0.0), vec3(1.0));
	}
	COLOR = base;
}
