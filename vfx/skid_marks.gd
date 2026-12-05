extends Spatial
# Tyre marks left on the road. One shared node per race scene (group "skid_marks"), found
# or created by VehicleFX, so eight cars cost one pool and not eight.
#
# Each mark is a soft-edged ribbon (three vertices across, alpha 0 at the edges) lying just
# above the road. Ribbons are built in fixed-size chunks. Work only happens when a car has
# moved far enough to lay one more segment (a few times a second per car), and only the
# chunk being filled is rebuilt. Finished chunks are static meshes. When the pool is full
# the oldest chunk is recycled, so the total cost is capped: POOL draw calls at most.
#
# GLES2: SpatialMaterial with vertex colour alpha, no textures, no GPU particles.

const POOL: int = 24             # chunks in the whole scene
const SEGS_PER_CHUNK: int = 36   # ribbon segments in one chunk
const STEP: float = 0.45         # metres of travel between segments
const LIFT: float = 0.035        # metres above the road, enough to beat z-fighting
const BREAK_DIST: float = 2.5    # a longer gap than this starts a new ribbon

var _chunks: Array = []          # {mi: MeshInstance, verts: PoolVector3Array, cols: PoolColorArray, segs: int, owner: int, serial: int}
var _streams: Dictionary = {}    # stream id -> {pos: Vector3, right: Vector3, chunk: int, has: bool}
var _serial: int = 0
var _mat: SpatialMaterial = null
var segments_laid: int = 0

func _ready() -> void:
	add_to_group("skid_marks")
	set_as_toplevel(true)
	global_transform = Transform.IDENTITY
	_mat = SpatialMaterial.new()
	_mat.flags_unshaded = true
	_mat.flags_transparent = true
	_mat.vertex_color_use_as_albedo = true
	_mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	_mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)

# stream: one id per wheel of one car. pos/normal: where the tyre meets the road.
# right: unit vector across the tyre. width: ribbon width in metres. strength 0..1 darkness.
func lay(stream: int, pos: Vector3, normal: Vector3, right: Vector3, width: float, strength: float, tint: Color = Color(0.02, 0.02, 0.025)) -> void:
	var st: Dictionary = _streams.get(stream, {})
	var p: Vector3 = pos + normal * LIFT
	if st.empty() or not st["has"]:
		_streams[stream] = {"pos": p, "right": right, "chunk": -1, "has": true, "lastw": width}
		return
	var d: float = (p - st["pos"]).length()
	if d < STEP:
		return
	if d > BREAK_DIST:
		# the car left the ground or teleported: start a fresh ribbon
		_streams[stream] = {"pos": p, "right": right, "chunk": -1, "has": true, "lastw": width}
		return
	var ci: int = int(st["chunk"])
	if ci < 0 or ci >= _chunks.size() or _chunks[ci]["owner"] != stream or _chunks[ci]["segs"] >= SEGS_PER_CHUNK:
		ci = _acquire(stream)
		st["chunk"] = ci
	var c: Dictionary = _chunks[ci]
	var a: Vector3 = st["pos"]
	var ra: Vector3 = st["right"]
	var wa: float = float(st["lastw"]) * 0.5
	var wb: float = width * 0.5
	var col_edge: Color = Color(tint.r, tint.g, tint.b, 0.0)
	var col_mid: Color = Color(tint.r, tint.g, tint.b, clamp(strength, 0.0, 1.0))
	var a_l: Vector3 = a - ra * wa
	var a_c: Vector3 = a
	var a_r: Vector3 = a + ra * wa
	var b_l: Vector3 = p - right * wb
	var b_c: Vector3 = p
	var b_r: Vector3 = p + right * wb
	var v: PoolVector3Array = c["verts"]
	var k: PoolColorArray = c["cols"]
	# left half quad, right half quad: (a_l, a_c, b_c) (a_l, b_c, b_l) (a_c, a_r, b_r) (a_c, b_r, b_c)
	v.append(a_l); v.append(a_c); v.append(b_c)
	v.append(a_l); v.append(b_c); v.append(b_l)
	v.append(a_c); v.append(a_r); v.append(b_r)
	v.append(a_c); v.append(b_r); v.append(b_c)
	k.append(col_edge); k.append(col_mid); k.append(col_mid)
	k.append(col_edge); k.append(col_mid); k.append(col_edge)
	k.append(col_mid); k.append(col_edge); k.append(col_edge)
	k.append(col_mid); k.append(col_edge); k.append(col_mid)
	c["verts"] = v
	c["cols"] = k
	c["segs"] = int(c["segs"]) + 1
	_commit(c)
	segments_laid += 1
	st["pos"] = p
	st["right"] = right
	st["lastw"] = width

func release(stream: int) -> void:
	# the wheel stopped marking: the next lay() starts a new ribbon instead of joining
	if _streams.has(stream):
		_streams[stream]["has"] = false

func _acquire(stream: int) -> int:
	_serial += 1
	if _chunks.size() < POOL:
		var mi: MeshInstance = MeshInstance.new()
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var c: Dictionary = {"mi": mi, "verts": PoolVector3Array(), "cols": PoolColorArray(), "segs": 0, "owner": stream, "serial": _serial}
		_chunks.append(c)
		return _chunks.size() - 1
	# recycle the oldest chunk
	var oldest: int = 0
	for i in range(_chunks.size()):
		if int(_chunks[i]["serial"]) < int(_chunks[oldest]["serial"]):
			oldest = i
	var o: Dictionary = _chunks[oldest]
	o["verts"] = PoolVector3Array()
	o["cols"] = PoolColorArray()
	o["segs"] = 0
	o["owner"] = stream
	o["serial"] = _serial
	(o["mi"] as MeshInstance).mesh = null
	return oldest

func _commit(c: Dictionary) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = c["verts"]
	arrays[Mesh.ARRAY_COLOR] = c["cols"]
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	(c["mi"] as MeshInstance).mesh = m
	# the mesh is rebuilt in world space already, so give it a generous cull box
	(c["mi"] as MeshInstance).extra_cull_margin = 0.0

# Scene-wide smoke cap. Tyre smoke is the expensive part (a pooled CPUParticles pair per car), so
# only `cap` cars may smoke at the same time, however many are sliding. The player always gets a
# slot: if the slots are full the oldest non-player car is bumped. The worst case live puff count
# is therefore cap * 2 wheels * pool, not cars * 2 * pool.
var _smoke_slots: Array = []

func smoke_ok(id: int, is_player: bool, cap: int) -> bool:
	if _smoke_slots.has(id):
		return true
	if _smoke_slots.size() < cap:
		_smoke_slots.append(id)
		return true
	if is_player:
		_smoke_slots.pop_front()
		_smoke_slots.append(id)
		return true
	return false

func smoke_release(id: int) -> void:
	_smoke_slots.erase(id)
