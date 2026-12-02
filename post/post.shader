shader_type canvas_item;

uniform sampler2D lut_texture;
uniform float lut_strength : hint_range(0.0, 1.0) = 0.65;
uniform float exposure : hint_range(0.5, 2.0) = 1.08;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float ca_strength : hint_range(0.0, 0.02) = 0.0025;
uniform float radial_blur_strength : hint_range(0.0, 0.08) = 0.0;
uniform float nitro_distortion : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.1) = 0.015;

vec3 filmic_tonemap(vec3 x) {
	vec3 a = max(vec3(0.0), x - vec3(0.004));
	return (a * (6.2 * a + 0.5)) / (a * (6.2 * a + 1.7) + 0.06);
}

vec3 sample_lut(vec3 col) {
	// 16x16x16 LUT packed as 256x16 2D horizontal strip (GLES2-safe, no 3D textures)
	float slice = clamp(col.b, 0.0, 1.0) * 15.0;
	float slice0 = floor(slice);
	float slice1 = min(15.0, slice0 + 1.0);
	float frac = slice - slice0;

	float u0 = (slice0 + clamp(col.r, 0.0, 1.0) * 0.9375 + 0.03125) / 16.0;
	float u1 = (slice1 + clamp(col.r, 0.0, 1.0) * 0.9375 + 0.03125) / 16.0;
	float v = clamp(col.g, 0.0, 1.0) * 0.9375 + 0.03125;

	vec3 c0 = texture(lut_texture, vec2(u0, v)).rgb;
	vec3 c1 = texture(lut_texture, vec2(u1, v)).rgb;
	return mix(c0, c1, frac);
}

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// GLES2 delivers SCREEN_TEXTURE bottom-up relative to canvas UVs, so sample it flipped.
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec2 dir = uv - vec2(0.5);
	float dist = length(dir);

	// Subtle nitro lens warp
	if (nitro_distortion > 0.001) {
		uv = vec2(0.5) + dir * (1.0 - nitro_distortion * 0.04 * dist);
	}

	// Fixed-count radial speed blur (6 taps, GLES2-safe)
	vec3 col = vec3(0.0);
	if (radial_blur_strength > 0.0005) {
		vec2 step_uv = dir * radial_blur_strength * 0.25;
		col += texture(SCREEN_TEXTURE, uv).rgb;
		col += texture(SCREEN_TEXTURE, uv - step_uv * 1.0).rgb;
		col += texture(SCREEN_TEXTURE, uv - step_uv * 2.0).rgb;
		col += texture(SCREEN_TEXTURE, uv - step_uv * 3.0).rgb;
		col += texture(SCREEN_TEXTURE, uv - step_uv * 4.0).rgb;
		col += texture(SCREEN_TEXTURE, uv - step_uv * 5.0).rgb;
		col /= 6.0;
	} else {
		col = texture(SCREEN_TEXTURE, uv).rgb;
	}

	// Chromatic aberration at screen edges
	float ca = ca_strength * (1.0 + nitro_distortion * 2.2) * dist;
	if (ca > 0.0001) {
		col.r = texture(SCREEN_TEXTURE, uv + dir * ca).r;
		col.b = texture(SCREEN_TEXTURE, uv - dir * ca).b;
	}

	// Filmic tonemap + LUT
	col = filmic_tonemap(col * exposure);
	if (lut_strength > 0.001) {
		col = mix(col, sample_lut(col), lut_strength);
	}

	// Vignette + subtle film grain
	float vig = smoothstep(0.95, 0.25, dist * (1.0 + vignette_strength));
	col *= mix(1.0 - vignette_strength, 1.0, vig);
	col += (hash12(uv * 512.0 + vec2(TIME, TIME * 0.37)) - 0.5) * grain_strength;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
