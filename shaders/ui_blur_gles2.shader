shader_type canvas_item;

uniform vec2 direction = vec2(1.0, 0.0);
uniform vec2 texel_size = vec2(0.00208, 0.00370);
uniform float blur_radius : hint_range(0.0, 4.0) = 1.8;

void fragment() {
	vec2 step_uv = direction * texel_size * blur_radius;
	vec4 sum = texture(TEXTURE, UV) * 0.227027;
	sum += texture(TEXTURE, UV + step_uv * 1.0) * 0.1945946;
	sum += texture(TEXTURE, UV - step_uv * 1.0) * 0.1945946;
	sum += texture(TEXTURE, UV + step_uv * 2.0) * 0.1216216;
	sum += texture(TEXTURE, UV - step_uv * 2.0) * 0.1216216;
	sum += texture(TEXTURE, UV + step_uv * 3.0) * 0.054054;
	sum += texture(TEXTURE, UV - step_uv * 3.0) * 0.054054;
	COLOR = sum;
}
