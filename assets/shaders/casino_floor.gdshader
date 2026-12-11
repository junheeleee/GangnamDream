shader_type canvas_item;

// Keep the gold entrance at the end of the aisle. Only grade the room plate.
void fragment() {
	float entrance = 1.0 - smoothstep(0.02, 0.18,
			length((UV - vec2(0.63, 0.42)) * vec2(1.0, 1.5)));
	float reflection = (1.0 - entrance) * (0.46 + 0.20 * smoothstep(0.45, 0.82, UV.y));
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(light), reflection) * (1.0 - 0.26 * reflection);
}
