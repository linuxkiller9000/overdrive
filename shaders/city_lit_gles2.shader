shader_type spatial;
render_mode cull_back;

uniform vec4 spill_color : hint_color = vec4(0.0, 0.898, 1.0, 1.0);

void fragment() {
	float h = (CAMERA_MATRIX * vec4(VERTEX, 1.0)).y;
	float spill = smoothstep(12.0, 0.0, h) * 0.12;
	ALBEDO = mix(COLOR.rgb, spill_color.rgb, spill);
	ROUGHNESS = 0.92;
	METALLIC = 0.05;
	EMISSION = COLOR.rgb * 0.0 + spill_color.rgb * spill * 0.35;
}
