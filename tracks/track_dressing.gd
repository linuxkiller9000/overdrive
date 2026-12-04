class_name TrackDressing
extends Reference

# Cheap trackside dressing for circuits whose source geometry is bare (Cheste and
# Fuente Alamo are layout-only works in progress). Everything here is boxes and
# quads with flat SpatialMaterials, so it stays inside the GLES2 floor and adds no
# new textures or dependencies. The goal is what a player sees from the chase
# camera at speed: a wall where the wall should be, a post where a marshal stands,
# a gantry over the start line, crowd blocks where the stands are.

const TYRE_COLOR := Color(0.09, 0.09, 0.10)
const TYRE_BAND := Color(0.85, 0.12, 0.12)
const POST_COLOR := Color(0.86, 0.86, 0.84)
const POST_ROOF := Color(0.72, 0.18, 0.12)
const STEEL := Color(0.55, 0.57, 0.60)
const CROWD_A := Color(0.44, 0.45, 0.48)
const CROWD_B := Color(0.52, 0.33, 0.26)
const CROWD_C := Color(0.62, 0.63, 0.61)
# a people texture already licensed in the tree (leillo1975, CC BY 4.0) stands in for
# the crowd: tiled and mip-averaged it reads as a mass of people at distance instead
# of white speckle or a flat white slab
const CROWD_TEX := "res://tracks/jarama/tex/t_hk-people_arbor.png"

var _cache: Dictionary = {}

func _mat(c: Color, rough: float = 0.9) -> SpatialMaterial:
	var key: String = c.to_html() + str(rough)
	if _cache.has(key):
		return _cache[key]
	var m: SpatialMaterial = SpatialMaterial.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = 0.0
	m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	# a little self-illumination so faces turned away from the sun do not read black
	m.emission_enabled = true
	m.emission = c * 0.30
	m.emission_energy = 1.0
	_cache[key] = m
	return m

func _crowd_mat() -> SpatialMaterial:
	if _cache.has("crowd"):
		return _cache["crowd"]
	var m: SpatialMaterial = SpatialMaterial.new()
	if ResourceLoader.exists(CROWD_TEX):
		m.albedo_texture = load(CROWD_TEX)
		m.uv1_scale = Vector3(7.0, 1.0, 1.0)
		m.flags_transparent = true
		m.params_use_alpha_scissor = true
		m.params_alpha_scissor_threshold = 0.4
		m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	else:
		m.albedo_color = CROWD_A
	m.roughness = 0.95
	m.metallic = 0.0
	m.emission_enabled = true
	m.emission = Color(0.12, 0.12, 0.13)
	m.emission_energy = 1.0
	_cache["crowd"] = m
	return m

var _batch: Dictionary = {}

# Everything the dressing adds is batched into one mesh per material. A tyre wall is
# ~170 boxes; as individual MeshInstances that was 170 draw calls on a 260 budget.
func _st_for(mat: Material, key: String) -> SurfaceTool:
	if _batch.has(key):
		return _batch[key][0]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_batch[key] = [st, mat]
	return st

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	st.add_normal(n)
	st.add_uv(ua)
	st.add_vertex(a)
	st.add_normal(n)
	st.add_uv(ub)
	st.add_vertex(b)
	st.add_normal(n)
	st.add_uv(uc)
	st.add_vertex(c)

func _cube(st: SurfaceTool, center: Vector3, size: Vector3, basis: Basis) -> void:
	var h: Vector3 = size * 0.5
	var faces: Array = [
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var eu: float = abs(u.x) * h.x + abs(u.y) * h.y + abs(u.z) * h.z
		var ev: float = abs(v.x) * h.x + abs(v.y) * h.y + abs(v.z) * h.z
		var c: Vector3 = center + basis.xform(Vector3(n.x * h.x, n.y * h.y, n.z * h.z))
		var wu: Vector3 = basis.xform(u).normalized() * eu
		var wv: Vector3 = basis.xform(v).normalized() * ev
		var wn: Vector3 = basis.xform(n).normalized()
		var p0: Vector3 = c - wu - wv
		var p1: Vector3 = c + wu - wv
		var p2: Vector3 = c + wu + wv
		var p3: Vector3 = c - wu + wv
		_tri(st, p0, p1, p2, wn, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0))
		_tri(st, p0, p2, p3, wn, Vector2(0, 1), Vector2(1, 0), Vector2(0, 0))

func _box_mat(parent: Node, center: Vector3, size: Vector3, basis: Basis, mat: Material) -> MeshInstance:
	_cube(_st_for(mat, "mat" + str(mat.get_instance_id())), center, size, basis)
	return null

func _box(parent: Node, center: Vector3, size: Vector3, basis: Basis, c: Color) -> MeshInstance:
	_cube(_st_for(_mat(c), c.to_html()), center, size, basis)
	return null

func _flush(parent: Node) -> void:
	for k in _batch.keys():
		var st: SurfaceTool = _batch[k][0]
		var mat: Material = _batch[k][1]
		var mi: MeshInstance = MeshInstance.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		parent.add_child(mi)
	_batch.clear()

# points: centreline [Vector3]; width: road half width in metres.
func build(parent: Node, raw: Array, half_width: float = 6.0) -> void:
	if raw.size() < 8:
		return
	var points: Array = []
	for q in raw:
		if q is Vector3:
			points.append(q)
		elif q is Array and q.size() >= 3:
			points.append(Vector3(float(q[0]), float(q[1]), float(q[2])))
	var n: int = points.size()
	var root: Spatial = Spatial.new()
	root.name = "Dressing"
	parent.add_child(root)

	# 1. tyre walls on the outside of anything that curves
	var i: int = 4
	var placed: int = 0
	while i < n - 8:
		var p0: Vector3 = points[i]
		var pa: Vector3 = points[i - 4]
		var pb: Vector3 = points[i + 4]
		var turn: float = (pb - p0).normalized().angle_to((p0 - pa).normalized())
		if turn > 0.16:
			var fw: Vector3 = (pb - pa).normalized()
			var side: Vector3 = Vector3(-fw.z, 0.0, fw.x).normalized()
			var outward: Vector3 = side
			var cross: float = (pa - p0).cross(pb - p0).y
			if cross > 0.0:
				outward = -side
			var base: Vector3 = p0 + outward * (half_width + 7.0)
			base.y = p0.y
			var basis: Basis = Utils.basis_looking_at(fw)
			for k in range(3):
				var off: Vector3 = fw * (float(k) * 1.05)
				_box(root, base + off + Vector3(0, 0.22, 0), Vector3(1.0, 0.44, 0.9), basis, TYRE_COLOR)
				_box(root, base + off + Vector3(0, 0.66, 0), Vector3(1.0, 0.44, 0.9), basis, TYRE_COLOR)
				if k == 1:
					_box(root, base + off + Vector3(0, 0.9, 0), Vector3(1.0, 0.12, 0.92), basis, TYRE_BAND)
			placed += 1
			i += 10
			continue
		i += 3

	# 2. marshal posts, one every ~420 m on alternating sides
	var acc: float = 0.0
	var side_flip: bool = false
	for j in range(1, n):
		acc += points[j].distance_to(points[j - 1])
		if acc < 420.0:
			continue
		acc = 0.0
		side_flip = not side_flip
		var p: Vector3 = points[j]
		var fw2: Vector3 = (points[min(n - 1, j + 3)] - points[j - 1]).normalized()
		var sd: Vector3 = Vector3(-fw2.z, 0.0, fw2.x).normalized()
		if side_flip:
			sd = -sd
		var pos: Vector3 = p + sd * (half_width + 9.0)
		pos.y = p.y
		var b2: Basis = Utils.basis_looking_at(fw2)
		_box(root, pos + Vector3(0, 1.1, 0), Vector3(2.4, 2.2, 1.8), b2, POST_COLOR)
		_box(root, pos + Vector3(0, 2.35, 0), Vector3(2.9, 0.18, 2.2), b2, POST_ROOF)

	# 3. start gantry over the line
	var p_start: Vector3 = points[0]
	var fw3: Vector3 = (points[min(n - 1, 6)] - points[0]).normalized()
	var b3: Basis = Utils.basis_looking_at(fw3)
	var lat: Vector3 = b3.x
	_box(root, p_start + lat * (half_width + 1.2) + Vector3(0, 3.4, 0), Vector3(0.5, 6.8, 0.5), b3, STEEL)
	_box(root, p_start - lat * (half_width + 1.2) + Vector3(0, 3.4, 0), Vector3(0.5, 6.8, 0.5), b3, STEEL)
	_box(root, p_start + Vector3(0, 6.6, 0), Vector3((half_width + 1.4) * 2.0, 0.8, 1.0), b3, STEEL)

	# 4. crowd blocks: two tiers of stand on the pit side near the line
	for t in range(2):
		var dist: float = 40.0 + float(t) * 90.0
		var idx: int = min(n - 1, int(dist))
		var pp: Vector3 = points[idx]
		var fw4: Vector3 = (points[min(n - 1, idx + 4)] - points[max(0, idx - 1)]).normalized()
		var b4: Basis = Utils.basis_looking_at(fw4)
		var s4: Vector3 = -b4.x * (half_width + 16.0)
		var c4: Vector3 = pp + s4
		c4.y = pp.y
		# three stepped tiers so the silhouette reads as a stand from the chase camera
		var seat: Color = CROWD_A if t == 0 else CROWD_B
		for tier_i in range(3):
			var h: float = 1.5 + float(tier_i) * 1.4
			var back: Vector3 = -b4.x * (float(tier_i) * 2.6)
			_box(root, c4 + back + Vector3(0, h * 0.5, 0), Vector3(34.0, h, 3.0), b4, seat)
			# crowd on the front face of each tier
			_box_mat(root, c4 + back - b4.x * 1.42 + Vector3(0, h + 0.55, 0), Vector3(34.0, 1.1, 0.12), b4, _crowd_mat())
			_box(root, c4 + back + Vector3(0, h + 1.32, 0), Vector3(34.0, 0.3, 3.0), b4, CROWD_C)
		_box(root, c4 - b4.x * 5.6 + Vector3(0, 6.4, 0), Vector3(35.0, 0.3, 9.0), b4, STEEL)


	# 5. hoardings along the barriers: the flat panels every real circuit has, and the
	# cheapest way to make an empty verge read as a venue rather than a field
	var HOARD: Array = [Color(0.86, 0.86, 0.84), Color(0.24, 0.28, 0.34), Color(0.52, 0.16, 0.14), Color(0.30, 0.38, 0.50)]
	var hacc: float = 0.0
	var hside: bool = true
	var hi: int = 0
	for j in range(1, n):
		hacc += points[j].distance_to(points[j - 1])
		if hacc < 64.0:
			continue
		hacc = 0.0
		var hp: Vector3 = points[j]
		var hfw: Vector3 = (points[min(n - 1, j + 3)] - points[max(0, j - 1)]).normalized()
		var hb: Basis = Utils.basis_looking_at(hfw)
		var hs: Vector3 = hb.x if hside else -hb.x
		hside = not hside
		var hpos: Vector3 = hp + hs * (half_width + 3.6)
		hpos.y = hp.y
		var col: Color = HOARD[hi % HOARD.size()]
		hi += 1
		# panel sits on the ground, posts at both ends, rail along the top: nothing floats
		_box(root, hpos + Vector3(0, 0.72, 0), Vector3(6.0, 1.34, 0.10), hb, col)
		_box(root, hpos + Vector3(0, 1.45, 0), Vector3(6.1, 0.12, 0.16), hb, STEEL)
		for e in [-1, 1]:
			_box(root, hpos + hb.x * (3.0 * e) + Vector3(0, 0.75, 0), Vector3(0.12, 1.5, 0.14), hb, STEEL)

	# 6. braking boards before each corner: three posts counting the corner down
	for j in range(4, n - 8):
		var b0: Vector3 = points[j]
		var ba: Vector3 = points[j - 4]
		var bb: Vector3 = points[j + 4]
		var turn2: float = (bb - b0).normalized().angle_to((b0 - ba).normalized())
		if turn2 <= 0.16:
			continue
		var bfw: Vector3 = (bb - ba).normalized()
		var bbasis: Basis = Utils.basis_looking_at(bfw)
		var cross2: float = (ba - b0).cross(bb - b0).y
		var out2: Vector3 = -bbasis.x if cross2 > 0.0 else bbasis.x
		for step_k in range(3):
			var back_idx: int = max(0, j - (step_k + 1) * 6)
			var bp: Vector3 = points[back_idx] + out2 * (half_width + 3.2)
			bp.y = points[back_idx].y
			_box(root, bp + Vector3(0, 1.55, 0), Vector3(0.09, 1.9, 0.09), bbasis, STEEL)
			_box(root, bp + Vector3(0, 2.35, 0), Vector3(0.1, 0.85, 1.25), bbasis, Color(0.90, 0.90, 0.88))
		j += 6

	_flush(root)
	print("[Dressing] tyre walls=", placed, " posts + gantry + stands + hoardings + boards placed")
