shader_type canvas_item;
render_mode unshaded;

uniform vec4 shade_color : source_color = vec4(0.015, 0.018, 0.022, 0.90);

uniform float caption_top : hint_range(0.0, 1.0) = 0.69;

void fragment() {
	float band = smoothstep(caption_top - 0.03, caption_top + 0.01, UV.y);
	COLOR = vec4(shade_color.rgb, shade_color.a * band);
}
