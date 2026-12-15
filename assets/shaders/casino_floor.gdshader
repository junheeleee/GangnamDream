shader_type canvas_item;

uniform vec4 neon : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float motion : hint_range(0.0, 1.0) = 0.0;
uniform float bloom : hint_range(0.0, 1.5) = 0.0;

// Only the room plate catches the signs. Keep the aisle and HUD quiet.
void fragment() {
	vec2 uv = UV;
	float t = TIME * motion;
	float entrance = 1.0 - smoothstep(0.02, 0.18,
			length((uv - vec2(0.63, 0.42)) * vec2(1.0, 1.5)));
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	float sides = smoothstep(0.22, 0.5, abs(uv.x - 0.5));
	float aisle = abs(uv.y - 0.49);
	float sweep = 0.5 + 0.5 * cos(uv.x * 21.0 - t * 1.55 + aisle * 6.0);
	float gold = 0.5 + 0.5 * sin(uv.y * 11.0 + t * 1.12 + uv.x * 5.0);
	vec3 glow = mix(neon.rgb, vec3(1.0, 0.56, 0.15), gold * gold);
	float lamps = smoothstep(0.20, 0.79, light);
	float carpet = smoothstep(0.54, 0.91, uv.y) * (0.7 + 0.3 * sin(uv.x * 73.0 + t));
	float edges = (0.18 + 0.82 * sides) * (1.0 - entrance);
	float reflection = edges * (0.14 + 0.57 * lamps + 0.14 * carpet);
	COLOR.rgb = mix(COLOR.rgb, vec3(light), 0.18 * (1.0 - entrance));
	COLOR.rgb += glow * reflection * (0.54 + 0.72 * sweep + 1.45 * bloom);
}
