shader_type canvas_item;

uniform vec4 fill_color : hint_color = vec4(0.0706, 0.1020, 0.1804, 0.84);
uniform vec4 edge_color : hint_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform float slant : hint_range(0.0, 0.25) = 0.06;
uniform float border_width : hint_range(0.002, 0.05) = 0.014;

void fragment() {
	float x_shift = (1.0 - UV.y) * slant;
	float left_edge = x_shift;
	float right_edge = 1.0 - (slant - x_shift);
	if (UV.x < left_edge || UV.x > right_edge) {
		discard;
	}
	bool is_border = (UV.x - left_edge < border_width) || (right_edge - UV.x < border_width)
		|| (UV.y < border_width * 2.0) || (1.0 - UV.y < border_width * 2.0);
	COLOR = is_border ? edge_color : fill_color;
}
