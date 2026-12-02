shader_type canvas_item;

// 0=Off, 1=Protanopia, 2=Deuteranopia, 3=Tritanopia (GLES2-safe matrix remapping)
uniform int mode = 0;

void fragment() {
	vec4 c = texture(SCREEN_TEXTURE, SCREEN_UV);
	vec3 rgb = c.rgb;
	if (mode == 1) {
		rgb = vec3(
			rgb.r * 0.567 + rgb.g * 0.433,
			rgb.r * 0.558 + rgb.g * 0.442,
			rgb.g * 0.242 + rgb.b * 0.758
		);
	} else if (mode == 2) {
		rgb = vec3(
			rgb.r * 0.625 + rgb.g * 0.375,
			rgb.r * 0.700 + rgb.g * 0.300,
			rgb.g * 0.300 + rgb.b * 0.700
		);
	} else if (mode == 3) {
		rgb = vec3(
			rgb.r * 0.950 + rgb.g * 0.050,
			rgb.g * 0.433 + rgb.b * 0.567,
			rgb.g * 0.475 + rgb.b * 0.525
		);
	}
	COLOR = vec4(clamp(rgb, 0.0, 1.0), c.a);
}
