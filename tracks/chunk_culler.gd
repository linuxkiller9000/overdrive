class_name ChunkCuller
extends Node

# Visual-only chunk visibility. Toggles MeshInstance.visible per chunk, never frees or rebuilds
# anything, never touches physics, AI, race state or networking (collision lives on a separate
# StaticBody that is not a child of any culled chunk).
#
# Hysteresis: a hidden chunk becomes visible when its AABB comes within ENTER_M of the camera
# frustum; a visible chunk is hidden only when it is more than LEAVE_M outside the frustum.
# Cost: 24 chunks x 6 planes x 8 corners, every CHECK_EVERY frames.

const ENTER_M: float = 30.0
const LEAVE_M: float = 60.0
const CHECK_EVERY: int = 3

var enabled: bool = true
var max_distance: float = 0.0   # 0 = off; hide chunks whose AABB never comes nearer than this to the camera
var chunks: Array = []     # MeshInstance
var _aabbs: Array = []     # AABB in world space
var _shown: Array = []     # bool
var _frame: int = 0
var toggles: int = 0

func register(mi: MeshInstance) -> void:
	chunks.append(mi)
	_aabbs.append(mi.global_transform.xform(mi.get_aabb()))
	_shown.append(true)

func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		for i in range(chunks.size()):
			chunks[i].visible = true
			_shown[i] = true

func _outside_by(planes: Array, box: AABB, margin: float) -> bool:
	# True if the box lies fully beyond `margin` metres outside any single frustum plane.
	for pl in planes:
		var nearest_inside: float = -INF
		for k in range(8):
			var c: Vector3 = box.position + Vector3(
				box.size.x if (k & 1) != 0 else 0.0,
				box.size.y if (k & 2) != 0 else 0.0,
				box.size.z if (k & 4) != 0 else 0.0)
			# Godot frustum planes face outward: distance_to > 0 means outside
			nearest_inside = max(nearest_inside, -pl.distance_to(c))
		if nearest_inside < -margin:
			return true
	return false

func _process(_delta: float) -> void:
	if not enabled or chunks.empty():
		return
	_frame += 1
	if _frame % CHECK_EVERY != 0:
		return
	var cam: Camera = get_viewport().get_camera()
	if cam == null:
		return
	var planes: Array = cam.get_frustum()
	var co: Vector3 = cam.global_transform.origin
	for i in range(chunks.size()):
		var margin: float = LEAVE_M if _shown[i] else ENTER_M
		var out: bool = _outside_by(planes, _aabbs[i], margin)
		if not out and max_distance > 0.0:
			var b: AABB = _aabbs[i]
			var q: Vector3 = Vector3(
				clamp(co.x, b.position.x, b.position.x + b.size.x),
				clamp(co.y, b.position.y, b.position.y + b.size.y),
				clamp(co.z, b.position.z, b.position.z + b.size.z))
			out = co.distance_to(q) > max_distance + (40.0 if _shown[i] else 0.0)
		if _shown[i] and out:
			_shown[i] = false
			chunks[i].visible = false
			toggles += 1
		elif (not _shown[i]) and (not out):
			_shown[i] = true
			chunks[i].visible = true
			toggles += 1

func visible_count() -> int:
	var n: int = 0
	for s in _shown:
		if s:
			n += 1
	return n
