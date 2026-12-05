shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 top_color : hint_color = vec4(0.17, 0.38, 0.74, 1.0);
uniform vec4 horizon_color : hint_color = vec4(0.80, 0.84, 0.86, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.5, 0.8);
uniform vec4 sun_color : hint_color = vec4(1.0, 0.86, 0.62, 1.0);
// sun disc: gain and tightness of the core, strength of the wide glow. Defaults are the old look.
uniform float disc_gain = 1.5;
uniform float disc_pow = 600.0;
uniform float halo_gain = 0.18;
// What the sky dome shows below the horizon: the haze colour, so ground fog and sky meet
// without a hard line.
uniform vec4 ground_color : hint_color = vec4(0.68, 0.74, 0.82, 1.0);
// how far above the horizon the cloud layer fades in. The chase camera spends the whole
// race in this band, so a look that wants clouds on screen pulls this down.
uniform float cloud_horizon = 0.22;
varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color.rgb, top_color.rgb, pow(h, 0.5));
	vec3 sd = normalize(sun_dir);
	float s = max(dot(d, sd), 0.0);
	// clouds on a projected plane
	float cl = 0.0;
	if (d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.18) * 0.9 + vec2(3.7, 1.3);
		float n = fbm(uv);
		cl = smoothstep(0.50, 0.78, n) * smoothstep(0.0, cloud_horizon, d.y);
	}
	vec3 cloud_col = mix(vec3(0.93, 0.93, 0.95), vec3(0.62, 0.66, 0.74), clamp(cl * 1.2, 0.0, 1.0) * 0.5);
	cloud_col += sun_color.rgb * pow(s, 8.0) * 0.25;
	col = mix(col, cloud_col, cl * 0.9);
	col += sun_color.rgb * (pow(s, disc_pow) * disc_gain + pow(s, 24.0) * halo_gain + pow(s, 4.0) * 0.06);
	// below horizon fades to haze
	col = mix(col, ground_color.rgb, smoothstep(0.04, -0.10, d.y));
	ALBEDO = col;
}
