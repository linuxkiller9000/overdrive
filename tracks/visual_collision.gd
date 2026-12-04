extends Reference
# The converters' col_*.obj files only hold the road surface, so anything off the road (verge, grass, dirt,
# gravel, kerbs, barriers, tyre walls) had no physics and a car that left the tarmac fell through the map.
# These surfaces collide straight from the visual mesh. Foliage, fences, crowds, props and the 23k-triangle
# catch fencing stay out.

static func is_solid_surface(key: String) -> bool:
	var k: String = key.to_lower()
	for bad in ["tree", "fence", "valla", "people", "spectator", "metal", "stairs", "logo", "atlas", "color", "brdga", "poutre", "speeddreams", "_218"]:
		if k.find(bad) != -1:
			return false
	for good in ["grass", "dirt", "sand", "gravel", "curb", "kerb", "barr", "bar-gr", "rail", "wall", "tirewall", "concrete", "hierba", "arena", "piano", "pared", "verde"]:
		if k.find(good) != -1:
			return true
	return false

# Triangle list (3 vertices per face) of one surface of a mesh.
static func faces_of(mesh: Mesh, surface: int) -> PoolVector3Array:
	var out: PoolVector3Array = PoolVector3Array()
	var arr: Array = mesh.surface_get_arrays(surface)
	var v: PoolVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PoolIntArray = arr[Mesh.ARRAY_INDEX]
	if idx != null and idx.size() > 0:
		for k in idx:
			out.append(v[k])
	else:
		out.append_array(v)
	return out
