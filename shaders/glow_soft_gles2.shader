shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec4 glow_color : hint_color = vec4(1.0, 0.18, 0.53, 1.0);
uniform float strength = 0.35;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float f = clamp(1.0 - length(p), 0.0, 1.0);
	ALBEDO = glow_color.rgb * f * f * strength;
}
