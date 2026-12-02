shader_type spatial;
// Scorch and soot overlay for damaged cars. Local-space procedural noise, no textures. GLES2 safe.
uniform float damage = 0.0;
varying vec3 lp;

float h(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h(i), h(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h(i + vec3(0.0, 1.0, 0.0)), h(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(h(i + vec3(0.0, 0.0, 1.0)), h(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h(i + vec3(0.0, 1.0, 1.0)), h(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void vertex() {
	lp = VERTEX;
}
void fragment() {
	float n = vn(lp * 2.4) * 0.65 + vn(lp * 7.0) * 0.35;
	float thr = 1.0 - damage * 0.68;
	float scorch = smoothstep(thr - 0.10, thr + 0.04, n);
	float grime = vn(lp * 18.0);
	ALBEDO = mix(vec3(0.015, 0.012, 0.010), vec3(0.11, 0.07, 0.04), grime * (1.0 - scorch * 0.6));
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	ALPHA = clamp(max(scorch * 0.92, damage * 0.16), 0.0, 0.94);
}
