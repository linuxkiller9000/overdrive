shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Palette paint over a car's baked texture. The models carry the body colour inside their
// texture, so a plain albedo multiply fights any car whose texture is already coloured.
// This keeps the texture's shading (panel lines, lights, grille, glass, wheels) as luminance
// detail and drives the hue from the palette colour, so every car lands on the same six.
uniform vec4 base_color : hint_color = vec4(0.831, 0.686, 0.216, 1.0);
uniform sampler2D albedo_tex : hint_albedo;
// Mean luminance of albedo_tex, measured on the CPU when the material is built. The
// texture's shading is divided by it, so light and shade vary AROUND the palette colour
// instead of always below it: a dark baked texture multiplied straight onto gold reads
// olive-khaki no matter how warm the hue is.
uniform float lum_mean = 0.5;
// Per-look multiplier on the self-lit term (TrackLook.paint_emission_scale; night looks run hot).
uniform float emission_scale = 1.0;
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.20;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.34;

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float l = clamp(dot(t, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	// Shading multiplier, mean ~1.0 over the body. Dark trim (glass, grilles) stays dark,
	// lit panels go above the palette colour, and the small flat mix only anchors the hue:
	// the texture carries the panel lines, vents and grilles, so the paint never reads
	// as a flat see-through wrap. The material stays opaque - no alpha anywhere on it.
	float ln = clamp(l / max(lum_mean, 0.05), 0.0, 1.8);
	ALBEDO = base_color.rgb * mix(ln, 1.0, 0.30) + vec3(0.04 * min(ln, 1.0));
	// Self-lit term of the palette colour, strong enough that the panels the player
	// actually sees (rear and deck, mostly ambient-lit from the chase camera) hold the
	// palette value instead of falling to half-bright mud. Car paint holding its colour
	// under any light is the normal arcade look. Warm-weighted so a cool sky cannot pull
	// gold to khaki; the warm shift scales with the base colour's own saturation, so
	// white and grey paints get a neutral term and do not go cream.
	float base_sat = (max(base_color.r, max(base_color.g, base_color.b)) - min(base_color.r, min(base_color.g, base_color.b))) / max(max(base_color.r, max(base_color.g, base_color.b)), 0.01);
	vec3 warm = mix(vec3(1.0), vec3(1.0, 0.88, 0.50), clamp(base_sat * 1.3, 0.0, 1.0));
	EMISSION = base_color.rgb * warm * 0.45 * emission_scale * (0.25 + 0.75 * min(ln, 1.2));
	METALLIC = paint_metallic;
	ROUGHNESS = paint_roughness;
}
