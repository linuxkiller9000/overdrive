shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : hint_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform vec4 pearl_color : hint_color = vec4(1.0, 0.18, 0.53, 1.0);
uniform vec4 decal_color : hint_color = vec4(1.0, 1.0, 1.0, 1.0);
// 0=Metallic, 1=Matte, 2=Chrome, 3=Pearl
uniform int paint_type = 0;
// 0=None, 1=Dual Stripe, 2=Cyber Chevron, 3=Apex Side
uniform int decal_style = 0;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emissive_accent : hint_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform float nitro_glow : hint_range(0.0, 2.0) = 0.0;

float flake_noise(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float flake = flake_noise(UV * 260.0);

	vec3 paint = base_color.rgb;
	float met = 0.78;
	float rough = 0.22;
	float coat = 0.85;

	if (paint_type == 0) {
		paint = mix(base_color.rgb, vec3(0.9, 0.98, 1.0), flake * 0.14);
	} else if (paint_type == 1) {
		met = 0.12;
		rough = 0.78;
		coat = 0.10;
	} else if (paint_type == 2) {
		met = 0.98;
		rough = 0.06;
		coat = 1.20;
		paint = mix(base_color.rgb, vec3(0.92, 0.96, 1.0), 0.45 + fresnel * 0.35);
	} else {
		met = 0.65;
		rough = 0.18;
		coat = 1.05;
		paint = mix(base_color.rgb, pearl_color.rgb, fresnel * 0.72);
	}

	// Procedural decals (GLES2-safe UV masks)
	float decal_mask = 0.0;
	if (decal_style == 1) {
		float cx = abs(UV.x - 0.5);
		decal_mask = (cx > 0.03 && cx < 0.09) ? 1.0 : 0.0;
	} else if (decal_style == 2) {
		float chev = abs(fract(UV.y * 4.0 + abs(UV.x - 0.5) * 2.0) - 0.5);
		decal_mask = (chev < 0.08) ? 1.0 : 0.0;
	} else if (decal_style == 3) {
		decal_mask = (UV.x < 0.18 || UV.x > 0.82) ? 0.85 : 0.0;
	}
	paint = mix(paint, decal_color.rgb, decal_mask * 0.85);

	vec3 dirt_col = vec3(0.14, 0.13, 0.12);
	ALBEDO = mix(paint, dirt_col, dirt_amount * 0.65);
	METALLIC = met * (1.0 - dirt_amount * 0.5);
	ROUGHNESS = mix(rough, 0.84, dirt_amount);
	SPECULAR = clamp(0.45 + coat * 0.45, 0.0, 1.0);
	EMISSION = vec3(0.30, 0.65, 0.95) * fresnel * coat * 0.24 + emissive_accent.rgb * nitro_glow * 0.22;
}
