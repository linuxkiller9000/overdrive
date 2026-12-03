shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Palette paint over a car's baked texture. The models carry the body colour inside their
// texture, so a plain albedo multiply fights any car whose texture is already coloured.
// This keeps the texture's shading (panel lines, lights, grille, glass, wheels) as luminance
// detail and drives the hue from the palette colour, so every car lands on the same six.
uniform vec4 base_color : hint_color = vec4(0.831, 0.686, 0.216, 1.0);
uniform sampler2D albedo_tex : hint_albedo;
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.18;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.30;

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float l = clamp(dot(t, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	// 0.22 floor keeps the shadow side from going pure black; the texture supplies the rest
	// mix towards the flat paint so a strongly graded track cannot pull the hue off the palette
	ALBEDO = mix(base_color.rgb, base_color.rgb * (0.10 + 0.82 * l), 0.72);
	// A small self-lit term of the palette colour, so the hue survives a cool key light
	// (Neon District is the worst case) instead of drifting to khaki. Car paint holding its
	// colour under any light is the normal look, and this is one line rather than a track change.
	EMISSION = base_color.rgb * 0.22;
	METALLIC = paint_metallic;
	ROUGHNESS = paint_roughness;
}
