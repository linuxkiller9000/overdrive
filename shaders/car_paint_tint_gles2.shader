shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Palette paint, applied like real car paint: ONLY texels that belong to the body paint
// take the palette colour; glass, wheels, trim, lights, grilles and decals keep their
// own colour. The paint map (vehicle/car_paint_map.gd) says which meshes are body paint
// and what the original paint colour was; this shader keys on that colour per texel.
// Keyed texels keep their baked shading (panel lines, vents) as a luminance ratio, so
// the result reads as opaque paint, not a transparent film over the whole car.
uniform vec4 base_color : hint_color = vec4(0.831, 0.686, 0.216, 1.0);
uniform sampler2D albedo_tex : hint_albedo;
// Original paint colour of this surface (from the paint map). Saturated source: texels
// near its hue and saturated enough are paint. Low-saturation source (white/silver
// cars): bright, low-saturation texels near its luminance are paint.
uniform vec4 src_color : hint_color = vec4(0.8, 0.6, 0.1, 1.0);
// Mean luminance of the paint texels, so the baked shading normalises around the
// palette colour instead of dragging it dark.
uniform float lum_mean = 0.5;
// Per-look multiplier on the self-lit term (TrackLook.paint_emission_scale; night looks run hot).
uniform float emission_scale = 1.0;
uniform float paint_metallic : hint_range(0.0, 1.0) = 0.20;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.34;
// 1.0 on flat untextured paint materials and unmapped fallback cars: paint every texel.
uniform float force_paint : hint_range(0.0, 1.0) = 0.0;
// Which texel keys are active: 0 = hue key only, 1 = bright key only (white/silver
// bodies), 2 = both (liveries: coloured paint panels and a white/silver base on one texture).
uniform float bright_key : hint_range(0.0, 2.0) = 0.0;
// Wheel guard: wheels are NEVER paint, even when they share the body mesh (mapped or
// fallback cars). Two axle cylinders in car-canonical space: x = center y, y = center z,
// z = radius, w = enabled. mesh_to_car maps mesh-local vertices into that space.
uniform vec4 wheel0 = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 wheel1 = vec4(0.0, 0.0, 0.0, 0.0);
uniform mat4 mesh_to_car = mat4(1.0);
varying vec3 car_pos;

void vertex() {
	car_pos = (mesh_to_car * vec4(VERTEX, 1.0)).xyz;
}

float hue_of(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn;
	if (d < 0.02) {
		return 0.0;
	}
	float h;
	if (mx == c.r) {
		h = mod((c.g - c.b) / d, 6.0);
	} else if (mx == c.g) {
		h = (c.b - c.r) / d + 2.0;
	} else {
		h = (c.r - c.g) / d + 4.0;
	}
	return h / 6.0;
}

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float l = clamp(dot(t, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	float mx = max(t.r, max(t.g, t.b));
	float mn = min(t.r, min(t.g, t.b));
	float sat = (mx - mn) / max(mx, 0.02);
	float h = hue_of(t);
	float sh = hue_of(src_color.rgb);
	float slum = dot(src_color.rgb, vec3(0.299, 0.587, 0.114));
	float smx = max(src_color.r, max(src_color.g, src_color.b));
	float smn = min(src_color.r, min(src_color.g, src_color.b));
	float ssat = (smx - smn) / max(smx, 0.02);
	// Paint mask: hue match for saturated paint, bright low-saturation match for
	// white/silver paint. Glass, tyres and dark trim fail both keys and keep their colour.
	float dh = abs(h - sh);
	dh = min(dh, 1.0 - dh);
	float w_sat = (1.0 - smoothstep(0.05, 0.11, dh)) * smoothstep(0.20, 0.32, sat) * smoothstep(0.05, 0.10, l);
	float w_bright = smoothstep(0.38, 0.52, l) * (1.0 - smoothstep(0.16, 0.28, sat));
	float w = w_sat;
	if (bright_key > 1.5) {
		w = max(w_sat, w_bright);
	} else if (bright_key > 0.5) {
		w = w_bright;
	}
	w = max(w, force_paint);
	// Zero the paint weight inside the wheel cylinders. The guard stops a little under
	// the axle top (dy < 0.35r) so the fender lip above the wheel keeps its paint.
	if (wheel0.w > 0.5) {
		float dy0 = car_pos.y - wheel0.x;
		float dz0 = car_pos.z - wheel0.y;
		float r0 = wheel0.z * 0.95;
		if (dy0 * dy0 + dz0 * dz0 < r0 * r0 && dy0 < 0.35 * wheel0.z) {
			w = 0.0;
		}
	}
	if (wheel1.w > 0.5) {
		float dy1 = car_pos.y - wheel1.x;
		float dz1 = car_pos.z - wheel1.y;
		float r1 = wheel1.z * 0.95;
		if (dy1 * dy1 + dz1 * dz1 < r1 * r1 && dy1 < 0.35 * wheel1.z) {
			w = 0.0;
		}
	}
	// Shading multiplier, mean ~1.0 over the paint. Dark seams stay dark, lit panels go
	// above the palette colour, and the small flat mix anchors the hue. Opaque throughout.
	float ln = clamp(l / max(lum_mean, 0.05), 0.0, 1.8);
	vec3 paint = base_color.rgb * mix(ln, 1.0, 0.30) + vec3(0.04 * min(ln, 1.0));
	ALBEDO = mix(t, paint, w);
	// Self-lit term only under the paint, so trim and glass keep their own response.
	float base_sat = (max(base_color.r, max(base_color.g, base_color.b)) - min(base_color.r, min(base_color.g, base_color.b))) / max(max(base_color.r, max(base_color.g, base_color.b)), 0.01);
	vec3 warm = mix(vec3(1.0), vec3(1.0, 0.88, 0.50), clamp(base_sat * 1.3, 0.0, 1.0));
	EMISSION = base_color.rgb * warm * 0.45 * emission_scale * (0.25 + 0.75 * min(ln, 1.2)) * w;
	METALLIC = mix(0.0, paint_metallic, w);
	ROUGHNESS = mix(0.65, paint_roughness, w);
}
