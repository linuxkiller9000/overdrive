shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// World-space hull bar: camera-facing quad over a car. GLES2 safe, one quad per damaged car.
uniform float hull = 1.0;
varying float dist;
void vertex() {
	MODELVIEW_MATRIX = INV_CAMERA_MATRIX * mat4(CAMERA_MATRIX[0], CAMERA_MATRIX[1], CAMERA_MATRIX[2], WORLD_MATRIX[3]);
	dist = length(MODELVIEW_MATRIX[3].xyz);
}
void fragment() {
	vec2 uv = UV;
	float border = step(uv.x, 0.025) + step(1.0 - 0.025, uv.x) + step(uv.y, 0.12) + step(1.0 - 0.12, uv.y);
	vec3 col = vec3(0.36, 0.80, 0.38);
	if (hull < 0.6) { col = vec3(1.0, 0.72, 0.25); }
	if (hull < 0.3) { col = vec3(1.0, 0.30, 0.22); }
	float inner = (uv.x - 0.04) / 0.92;
	float fill = step(inner, hull) * step(0.12, uv.y) * step(uv.y, 0.88);
	vec3 c = mix(vec3(0.05, 0.05, 0.07), col, fill);
	if (border > 0.5) { c = vec3(0.02, 0.02, 0.03); }
	ALBEDO = c;
	ALPHA = (border > 0.5 ? 0.9 : (fill > 0.5 ? 0.95 : 0.6)) * (1.0 - smoothstep(70.0, 110.0, dist));
}
