shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 asphalt_color : hint_color = vec4(0.06, 0.07, 0.09, 1.0);
uniform vec4 puddle_tint : hint_color = vec4(0.08, 0.16, 0.28, 1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.72;
uniform float uv_scale = 0.08;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 24.0;
	float puddle = smoothstep(0.42, 0.72, value_noise(p * 0.35)) * wetness;
	float grain = value_noise(p * 6.0) * 0.06;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);

	ALBEDO = mix(asphalt_color.rgb + vec3(grain), puddle_tint.rgb, puddle * 0.45);
	METALLIC = puddle * 0.35;
	ROUGHNESS = mix(0.78, 0.12, puddle);
	SPECULAR = mix(0.35, 0.92, puddle);
	EMISSION = vec3(0.03, 0.12, 0.22) * puddle * fresnel * 0.55;
}
