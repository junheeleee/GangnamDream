shader_type canvas_item;
render_mode unshaded;

uniform vec4 shade_color : source_color = vec4(0.015, 0.018, 0.022, 0.90);

void fragment() {
	float band = smoothstep(0.66, 0.70, UV.y);
	COLOR = vec4(shade_color.rgb, shade_color.a * band);
}
