class_name RealDressing
extends Reference

# Roadside vegetation for the converted real circuits that shipped with bare ground
# (Jarama, Cheste, Fuente Alamo). The other three already carry trees in their meshes.
# Everything is merged into one ArrayMesh, so a whole forest costs one draw call instead
# of hundreds of nodes. GLES2 safe: vertex colours, one SpatialMaterial, no extra lights.

const SIDES: Array = [-1.0, 1.0]

static func _cone(verts: PoolVector3Array, norms: PoolVector3Array, cols: PoolColorArray,
		base: Vector3, radius: float, height: float, segs: int, col: Color) -> Array:
	var tip: Vector3 = base + Vector3(0, height, 0)
	for i in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0: Vector3 = base + Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1: Vector3 = base + Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var n0: Vector3 = Vector3(cos(a0), 0.55, sin(a0)).normalized()
		var n1: Vector3 = Vector3(cos(a1), 0.55, sin(a1)).normalized()
		var nt: Vector3 = Vector3(0, 1, 0)
		verts.push_back(p0); verts.push_back(p1); verts.push_back(tip)
		norms.push_back(n0); norms.push_back(n1); norms.push_back(nt)
		cols.push_back(col); cols.push_back(col); cols.push_back(col.lightened(0.06))
		verts.push_back(p0); verts.push_back(tip); verts.push_back(p1)
		norms.push_back(Vector3(0, -1, 0)); norms.push_back(Vector3(0, -1, 0)); norms.push_back(Vector3(0, -1, 0))
		cols.push_back(col.darkened(0.22)); cols.push_back(col.darkened(0.22)); cols.push_back(col.darkened(0.22))
	return [verts, norms, cols]

static func _box(verts: PoolVector3Array, norms: PoolVector3Array, cols: PoolColorArray,
		pos: Vector3, size: Vector3, col: Color) -> Array:
	var h: Vector3 = size * 0.5
	var faces: Array = [
		[Vector3(0, 0, 1), Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)],
		[Vector3(0, 0, -1), Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z)],
		[Vector3(1, 0, 0), Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z)],
		[Vector3(-1, 0, 0), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z)],
		[Vector3(0, 1, 0), Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z)]
	]
	for f in faces:
		var n: Vector3 = f[0]
		var a: Vector3 = pos + f[1]
		var b: Vector3 = pos + f[2]
		var c: Vector3 = pos + f[3]
		var d: Vector3 = pos + f[4]
		verts.push_back(a); verts.push_back(b); verts.push_back(c)
		verts.push_back(a); verts.push_back(c); verts.push_back(d)
		for k in range(6):
			norms.push_back(n)
			cols.push_back(col)
	return [verts, norms, cols]

static func _clear_of_track(samples: Array, p: Vector2, min_d: float) -> bool:
	for s in samples:
		if p.distance_squared_to(s) < min_d * min_d:
			return false
	return true

static func _ground_at(parent: Spatial, p: Vector3, fallback: float) -> float:
	var world: World = parent.get_world()
	if world == null:
		return fallback
	var space: PhysicsDirectSpaceState = world.direct_space_state
	if space == null:
		return fallback
	var hit: Dictionary = space.intersect_ray(Vector3(p.x, p.y + 220.0, p.z), Vector3(p.x, p.y - 220.0, p.z))
	if hit.empty():
		return fallback
	return float(hit["position"].y)

# density: chance of a clump per 8 m step per side. near_m/far_m: how far off the road.
static func add_forest(parent: Spatial, path: Path, ground_height: float, density: float, seed_v: int, near_m: float = 34.0, far_m: float = 155.0, greens_override: Array = []) -> int:
	if path == null or path.curve == null:
		return 0
	var curve: Curve3D = path.curve
	var length: float = curve.get_baked_length()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_v
	# one mesh per 160 m cell: a single track-sized mesh can never be frustum-culled, so the
	# whole forest was drawn (and shadow-drawn) every frame
	var cells: Dictionary = {}
	var greens: Array = greens_override if not greens_override.empty() else [Color(0.22, 0.38, 0.16), Color(0.26, 0.43, 0.19), Color(0.19, 0.34, 0.15), Color(0.30, 0.47, 0.21)]
	var trunk_col: Color = Color(0.20, 0.15, 0.11)
	var placed: int = 0
	# A circuit folds back on itself, so "34 m to the side of this segment" can still be
	# on top of another part of the lap. Sample the whole line and reject anything that
	# lands near any of it.
	var samples: Array = []
	var sd: float = 0.0
	while sd < length:
		var sp: Vector3 = curve.interpolate_baked(sd)
		samples.append(Vector2(sp.x, sp.z))
		sd += 8.0
	var step: float = 8.0
	var d: float = 0.0
	while d < length:
		var p: Vector3 = curve.interpolate_baked(d)
		var ahead: Vector3 = curve.interpolate_baked(fmod(d + 6.0, length))
		var fwd: Vector3 = ahead - p
		fwd.y = 0.0
		if fwd.length() < 0.01:
			d += step
			continue
		fwd = fwd.normalized()
		var right: Vector3 = Vector3(-fwd.z, 0, fwd.x)
		for side in SIDES:
			if rng.randf() > density:
				continue
			var n: int = 1 + int(rng.randf() * 2.0)
			for k in range(n):
				var lat: float = near_m + rng.randf() * (far_m - near_m)
				var along: float = rng.randf_range(-4.0, 4.0)
				var base: Vector3 = p + right * side * lat + fwd * along
				if not _clear_of_track(samples, Vector2(base.x, base.z), 26.0):
					continue
				base.y = _ground_at(parent, base, ground_height)
				var h: float = rng.randf_range(7.0, 17.0)
				var rad: float = h * rng.randf_range(0.20, 0.30)
				var col: Color = greens[int(rng.randf() * float(greens.size())) % greens.size()]
				var ckey: Vector2 = Vector2(floor(base.x / 160.0), floor(base.z / 160.0))
				if not cells.has(ckey):
					cells[ckey] = [PoolVector3Array(), PoolVector3Array(), PoolColorArray()]
				var verts: PoolVector3Array = cells[ckey][0]
				var norms: PoolVector3Array = cells[ckey][1]
				var cols: PoolColorArray = cells[ckey][2]
				var r: Array = _box(verts, norms, cols, base + Vector3(0, h * 0.16, 0), Vector3(h * 0.09, h * 0.32, h * 0.09), trunk_col)
				verts = r[0]; norms = r[1]; cols = r[2]
				r = _cone(verts, norms, cols, base + Vector3(0, h * 0.22, 0), rad, h * 0.62, 7, col)
				verts = r[0]; norms = r[1]; cols = r[2]
				r = _cone(verts, norms, cols, base + Vector3(0, h * 0.52, 0), rad * 0.72, h * 0.48, 7, col.lightened(0.05))
				verts = r[0]; norms = r[1]; cols = r[2]
				cells[ckey] = [verts, norms, cols]
				placed += 1
		d += step
	if cells.empty():
		return 0
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic = 0.0
	var tri_total: int = 0
	var ci: int = 0
	for key in cells:
		var cv: PoolVector3Array = cells[key][0]
		var arr: Array = []
		arr.resize(ArrayMesh.ARRAY_MAX)
		arr[ArrayMesh.ARRAY_VERTEX] = cv
		arr[ArrayMesh.ARRAY_NORMAL] = cells[key][1]
		arr[ArrayMesh.ARRAY_COLOR] = cells[key][2]
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, mat)
		var mi: MeshInstance = MeshInstance.new()
		mi.name = "RoadsideTrees"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		tri_total += int(cv.size() / 3)
		ci += 1
	print("[Dressing] %d trees, %d tris in %d cells" % [placed, tri_total, ci])
	return placed
