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
# root is the car model root: when given, wheel cylinders are found geometrically and
# painted meshes dipping into them get the shader wheel guard (wheels are never paint).
static func apply(meshes: Array, car_id: String, paint: Color, emission_scale: float = 1.0, metallic: float = 0.20, roughness: float = 0.34, root: Node = null) -> Array:
	var cmap: Dictionary = MAP.by_car(car_id)
	var mats: Array = []
	var wt: ImageTexture = _white_tex()
	var guard: Array = []
	if root != null:
		guard = _wheel_guard(root, car_id)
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
		if not guard.empty():
			var m2c: Transform = (root as Spatial).global_transform.affine_inverse() * mi.global_transform
			var low: AABB = m2c.xform(mi.get_aabb())
			var wheel_top: float = max(guard[0].x + guard[0].z, guard[1].x + guard[1].z)
			if low.position.y < wheel_top:
				sm.set_shader_param("mesh_to_car", m2c)
				sm.set_shader_param("wheel0", Plane(guard[0].x, guard[0].y, guard[0].z, 1.0))
				sm.set_shader_param("wheel1", Plane(guard[1].x, guard[1].y, guard[1].z, 1.0))
		mi.material_override = sm
		mats.append(sm)
	return mats

# Finds the two axle cylinders from the car's own geometry: the lowest vertices are
# almost all tyre, and they cluster at the front and rear axle z. Each cylinder gets
# centre (y_min + r, cluster z) and radius r from the cluster's farthest low vertex.
# Returns [front Vector3(cy, cz, r), rear Vector3(cy, cz, r)] or [] when unsure.
static func _wheel_guard(root: Node, car_id: String) -> Array:
	# GDScript has no static vars: cache on the model root's metadata instead, so a
	# garage repaint or a second paint call on the same model skips the vertex scan.
	if root.has_meta("wheel_guard"):
		return root.get_meta("wheel_guard")
	var out: Array = []
	var root_sp := root as Spatial
	if root_sp != null:
		var meshes: Array = []
		collect_meshes(root, meshes)
		# Pass 1: whole wheel MESHES. A wheel/tire/brake mesh has a round, wheel-sized
		# AABB sitting low and outboard: size.y ~= size.z in [0.4, 0.9], thinner in x.
		var wheels: Array = []   # of AABB in car space
		var pts: Array = []
		var y_min := 1e9
		for m in meshes:
			var mi: MeshInstance = m as MeshInstance
			var m2c: Transform = root_sp.global_transform.affine_inverse() * mi.global_transform
			var bb: AABB = m2c.xform(mi.get_aabb())
			var sy: float = bb.size.y
			var sz: float = bb.size.z
			var d: float = max(sy, sz)
			var ratio: float = min(sy, sz) / max(d, 0.01)
			if d > 0.40 and d < 0.95 and ratio > 0.70 and bb.size.x < 0.85 * d and abs(bb.get_center().x) > 0.40 and bb.get_center().y < 0.55:
				wheels.append(bb)
			for s in range(mi.mesh.get_surface_count()):
				var a: Array = mi.mesh.surface_get_arrays(s)
				var verts = a[Mesh.ARRAY_VERTEX]
				if verts == null or verts.size() == 0:
					continue
				var stride: int = int(max(1, verts.size() / 6000))
				var i := 0
				while i < verts.size():
					var p: Vector3 = m2c.xform(verts[i])
					if p.y < y_min:
						y_min = p.y
					pts.append(p)
					i += stride
		if wheels.size() >= 2:
			out = _axles_from_wheel_meshes(wheels)
		if out.empty() and pts.size() > 40:
			var band_y: float = y_min + 0.34
			var low: Array = []
			for p in pts:
				if p.y <= band_y:
					low.append(p)
			if low.size() > 40:
				out = _axles_from_low(pts, low, y_min)
	root.set_meta("wheel_guard", out)
	return out

# Merges detected wheel AABBs into front/rear axle cylinders: left and right wheels of
# one axle share their z; the cylinder takes the mean centre and the larger radius.
static func _axles_from_wheel_meshes(wheels: Array) -> Array:
	var zs: Array = []
	for bb in wheels:
		zs.append(bb.get_center().z)
	zs.sort()
	var axles: Array = []   # of { z, ys: [], rs: [] }
	for i in range(wheels.size()):
		var bb: AABB = wheels[i]
		var cz: float = bb.get_center().z
		var hit := -1
		for j in range(axles.size()):
			if abs(axles[j]["z"] - cz) < 0.45:
				hit = j
				break
		if hit == -1:
			axles.append({"z": cz, "y": bb.get_center().y, "r": max(bb.size.y, bb.size.z) * 0.5})
		else:
			axles[hit]["y"] = (axles[hit]["y"] + bb.get_center().y) * 0.5
			axles[hit]["r"] = max(axles[hit]["r"], max(bb.size.y, bb.size.z) * 0.5)
	if axles.size() < 2:
		return []
	# keep the two axles furthest apart (a car can show brake discs as a third match)
	var best_i := 0
	var best_j := 1
	var best_d := 0.0
	for i in range(axles.size()):
		for j in range(i + 1, axles.size()):
			if abs(axles[i]["z"] - axles[j]["z"]) > best_d:
				best_d = abs(axles[i]["z"] - axles[j]["z"])
				best_i = i
				best_j = j
	if best_d < 1.0:
		return []
	var out: Array = []
	for k in [best_i, best_j]:
		var r: float = axles[k]["r"]
		if r < 0.20 or r > 0.55:
			return []
		out.append(Vector3(axles[k]["y"], axles[k]["z"], r))
	return out

# 1D 2-means on the low vertices' z, then a radius per cluster. Vector3(cy, cz, r) each.
# The cluster centre z is refined onto the contact patch (verts within 3 cm of the
# ground). The radius comes from the vertical run of the tyre column: verts near the
# axle z on the outer third of the car's width form a solid run from the ground to the
# tyre top, then the wheel-arch void leaves an empty gap. First gap = tyre top = 2r.
static func _axles_from_low(pts: Array, low: Array, y_min: float) -> Array:
	var z0 := 1e9
	var z1 := -1e9
	for p in low:
		z0 = min(z0, p.z)
		z1 = max(z1, p.z)
	for _it in range(10):
		var n0 := 0
		var n1 := 0
		var s0 := 0.0
		var s1 := 0.0
		for p in low:
			if abs(p.z - z0) <= abs(p.z - z1):
				s0 += p.z
				n0 += 1
			else:
				s1 += p.z
				n1 += 1
		if n0 < 20 or n1 < 20:
			return []
		z0 = s0 / n0
		z1 = s1 / n1
	var out: Array = []
	for cz_raw in [z0, z1]:
		var cz: float = cz_raw
		var cp_s := 0.0
		var cp_n := 0
		var xs: Array = []
		for p in low:
			if p.y < y_min + 0.03 and abs(p.z - cz) < 0.8:
				cp_s += p.z
				cp_n += 1
				xs.append(abs(p.x))
		if cp_n >= 6:
			cz = cp_s / cp_n   # contact patch sits directly under the axle
		if xs.empty():
			return []
		xs.sort()
		var tire_x: float = xs[xs.size() / 2]   # median contact-patch x: the tyre, not a splitter
		var bins: Array = []
		bins.resize(30)
		for i in range(30):
			bins[i] = 0
		for p in pts:
			if abs(p.z - cz) < 0.2 and abs(p.x) > tire_x - 0.10:
				var b: int = int((p.y - y_min) / 0.04)
				if b >= 0 and b < 30:
					bins[b] += 1
		var run := 0
		while run < 30 and bins[run] >= 2:
			run += 1
		var tire_h: float = run * 0.04
		var r: float = tire_h * 0.5 * 0.90   # bias small: a clipped fender shows, a hidden tyre top does not
		if r < 0.20 or r > 0.55:
			return []
		out.append(Vector3(y_min + r, cz, r))
	if abs(out[0].y - out[1].y) < 1.0:
		return []   # wheelbase under a metre is not a car; do not guess
	return out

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
