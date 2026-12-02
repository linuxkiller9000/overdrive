shader_type canvas_item;

uniform float rain_intensity : hint_range(0.0, 1.0) = 0.75;
uniform float speed_factor : hint_range(0.5, 4.0) = 1.4;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV * vec2(24.0, 12.0);
	vec2 id = floor(uv);
	vec2 gv = fract(uv) - vec2(0.5);
	float n = hash21(id);
	float t = TIME * speed_factor + n * 6.2831;
	float y_drop = -sin(t + sin(t) * 0.5) * 0.42;
	float x_drop = (n - 0.5) * 0.5;
	float d = length((gv - vec2(x_drop, y_drop)) * vec2(1.0, 0.55));
	float drop_mask = smoothstep(0.14, 0.04, d) * rain_intensity;
	COLOR = vec4(0.62, 0.86, 1.0, drop_mask * 0.42);
}
