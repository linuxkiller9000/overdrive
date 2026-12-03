shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Palette paint over a car's baked texture. The models carry the body colour inside their
// texture, so a plain albedo multiply fights any car whose texture is already coloured.
// This keeps the texture's shading (panel lines, lights, grille, glass, wheels) as luminance
// detail and drives the hue from the palette colour, so every car lands on the same six.
uniform vec4 base_color : hint_color = vec4(0.831, 0.686, 0.216, 1.0);
uniform sampler2D albedo_tex : hint_albedo;
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.20;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.34;

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float l = clamp(dot(t, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	// Half the body keeps the texture's own light and shade (panel lines, haunches, rear deck),
	// half is flat paint so a graded track cannot pull the hue off the palette. The small neutral
	// term is what lets a black car read as a car: with no luminance of its own it has no value.
	ALBEDO = mix(base_color.rgb * (0.15 + 0.76 * l), base_color.rgb, 0.68) + vec3(0.05 * l);
	// A small self-lit term of the palette colour, so the hue survives a cool key light
	// (Neon District is the worst case) instead of drifting to khaki. Car paint holding its
	// colour under any light is the normal look, and this is one line rather than a track change.
	// Warm-weighted self-lit hue: a neutral term lets the cool sky ambient pull gold
	// toward khaki on raw-rendered (post-bypassed) circuits; leaning the blue channel
	// down keeps the palette hue warm in plain daylight.
	EMISSION = base_color.rgb * vec3(1.0, 0.90, 0.55) * 0.17;
	METALLIC = paint_metallic;
	ROUGHNESS = paint_roughness;
}
