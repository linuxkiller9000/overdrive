extends Reference
# The converters' col_*.obj files only hold the road surface, so anything off the road (verge, grass, dirt,
# gravel, kerbs, barriers, tyre walls) had no physics and a car that left the tarmac fell through the map.
# These surfaces collide straight from the visual mesh. Foliage, fences, crowds, props and the 23k-triangle
# catch fencing stay out.

static func is_solid_surface(key: String) -> bool:
	var k: String = key.to_lower()
	if k.begins_with("color"):
		return true   # untextured flat colour: only its upward-facing triangles are used, see faces_of
	for bad in ["tree", "fence", "valla", "people", "spectator", "metal", "stairs", "logo", "atlas", "brdga", "poutre", "speeddreams", "_218"]:
		if k.find(bad) != -1:
			return false
	for good in ["grass", "dirt", "sand", "gravel", "curb", "kerb", "barr", "bar-gr", "rail", "wall", "tirewall", "concrete", "hierba", "arena", "piano", "pared", "verde", "pit", "road1", "asfalto"]:
		if k.find(good) != -1:
			return true
	return false

# Triangle list (3 vertices per face) of one surface of a mesh.
static func faces_of(mesh: Mesh, surface: int, key: String = "") -> PoolVector3Array:
	var out: PoolVector3Array = PoolVector3Array()
	var arr: Array = mesh.surface_get_arrays(surface)
	var v: PoolVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PoolIntArray = arr[Mesh.ARRAY_INDEX]
	var flat_only: bool = key.to_lower().begins_with("color")
	var tri: PoolVector3Array = PoolVector3Array()
	if idx != null and idx.size() > 0:
		for k in idx:
			tri.append(v[k])
	else:
		tri = v
	if not flat_only:
		return tri
	var i: int = 0
	while i + 2 < tri.size():
		var n: Vector3 = (tri[i + 1] - tri[i]).cross(tri[i + 2] - tri[i])
		if n.length() > 0.0001 and abs(n.normalized().y) > 0.7:
			out.append(tri[i]); out.append(tri[i + 1]); out.append(tri[i + 2])
		i += 3
	return out
