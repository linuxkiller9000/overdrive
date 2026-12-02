shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 top_color : hint_color = vec4(0.031, 0.047, 0.122, 1.0);
uniform vec4 horizon_color : hint_color = vec4(0.376, 0.165, 0.392, 1.0);
uniform vec4 ground_color : hint_color = vec4(0.020, 0.027, 0.063, 1.0);

void fragment() {
	vec3 world_pos = (INV_CAMERA_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = normalize(world_pos - CAMERA_MATRIX[3].xyz);
	float up = smoothstep(0.0, 0.45, dir.y);
	float down = smoothstep(0.0, -0.25, dir.y);
	vec3 col = mix(horizon_color.rgb, top_color.rgb, up);
	col = mix(col, ground_color.rgb, down);
	ALBEDO = col;
	ALPHA = 1.0;
}
