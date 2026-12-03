extends Reference
# Shared palette-paint application for every place a car model is shown (race, garage,
# player setup, dev sheets). Only the surfaces the paint map marks as body paint take the
# palette colour; glass, wheels, trim, lights, badges and interior keep their original
# material. Cars with no map entry fall back to the old whole-car tint so their colour
# picker still works until their body surfaces get mapped.

const TINT: Shader = preload("res://shaders/car_paint_tint_gles2.shader")
const MAP = preload("res://vehicle/car_paint_map.gd")

static func collect_meshes(n: Node, into: Array) -> void:
	if n is MeshInstance:
		into.append(n)
	for c in n.get_children():
		collect_meshes(c, into)

# Paints the given meshes; returns the created ShaderMaterials so callers can keep
# driving base_color / emission_scale / paint_metallic (paint recipes, colour picker).
static func apply(meshes: Array, car_id: String, paint: Color, emission_scale: float = 1.0, metallic: float = 0.20, roughness: float = 0.34) -> Array:
	var cmap: Dictionary = MAP.by_car(car_id)
	var mats: Array = []
	var wt: ImageTexture = _white_tex()
	for m in meshes:
		var mi: MeshInstance = m as MeshInstance
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var src: Material = mi.mesh.surface_get_material(0)
		var e = cmap.get(mi.name)
		if e == null and cmap.empty():
			e = _legacy_entry(mi, src)
		if e == null:
			continue
		var sm := ShaderMaterial.new()
		sm.shader = TINT
		if int(e["k"]) == 0:
			# flat untextured paint material: no baked shading, paint is the colour
			sm.set_shader_param("albedo_tex", wt)
			sm.set_shader_param("src_color", Color(1, 1, 1))
			sm.set_shader_param("lum_mean", 1.0)
			sm.set_shader_param("force_paint", 1.0)
		else:
			if not (src is SpatialMaterial) or (src as SpatialMaterial).albedo_texture == null:
				continue
			var tex: Texture = (src as SpatialMaterial).albedo_texture
			sm.set_shader_param("albedo_tex", tex)
			sm.set_shader_param("src_color", Color(e["c"][0], e["c"][1], e["c"][2]))
			sm.set_shader_param("lum_mean", float(e["l"]))
			var k: int = int(e["k"])
			if k == 2:
				sm.set_shader_param("bright_key", 1.0)
			elif k == 3:
				sm.set_shader_param("bright_key", 2.0)
			if e.has("force"):
				sm.set_shader_param("force_paint", 1.0)
		sm.set_shader_param("base_color", paint)
		sm.set_shader_param("emission_scale", emission_scale)
		sm.set_shader_param("paint_metallic", metallic)
		sm.set_shader_param("paint_roughness", roughness)
		mi.material_override = sm
		mats.append(sm)
	return mats

# Unmapped car: NEVER touch textured surfaces (wheels, glass and lights must not pick up
# a whole-car tint); only big flat opaque SATURATED materials read as paint and take the
# palette. Bright whites/greys are too often wheels, trim or lights, so they stay factory.
# Cars whose body is baked into a texture stay their factory colour until the map covers them.
static func _legacy_entry(mi: MeshInstance, src: Material):
	if not (src is SpatialMaterial):
		return null
	var sm := src as SpatialMaterial
	if sm.albedo_texture != null:
		return null
	var c: Color = sm.albedo_color
	if sm.flags_transparent or c.a < 0.95:
		return null
	if c.s < 0.45:
		return null
	var tris := 0
	for s in range(mi.mesh.get_surface_count()):
		var a: Array = mi.mesh.surface_get_arrays(s)
		var idx = a[Mesh.ARRAY_INDEX]
		tris += (idx.size() / 3) if idx != null else (a[Mesh.ARRAY_VERTEX].size() / 3)
	if tris < 500:
		return null
	return {"k": 0}

# Mean luminance of a texture, so the tint shader can normalise the baked shading around
# the palette colour. Sampled small; this runs once per painted surface.
static func lum_mean(tex: Texture) -> float:
	var img: Image = tex.get_data()
	if img == null or img.get_width() == 0:
		return 0.5
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	img.lock()
	var s := 0.0
	for y in range(16):
		for x in range(16):
			var c: Color = img.get_pixel(x, y)
			s += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
	img.unlock()
	return clamp(s / 256.0, 0.05, 1.0)

static func _white_tex() -> ImageTexture:
	var img := Image.new()
	img.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(1, 1, 1))
	var t := ImageTexture.new()
	t.create_from_image(img, 0)
	return t
