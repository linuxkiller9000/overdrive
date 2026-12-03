class_name RaceSync
extends Node
# In-race position sync: every peer submits its player car's state at 20 Hz, the
# server validates (anti-cheat) and rebroadcasts unreliably; everyone else shows
# that peer as a non-physical avatar car that lerps to the latest state.
# Scope: positions only. Power-ups and takedowns have RPC entry points but no
# world effects yet.

static func _append_log(path: String, line: String) -> void:
	var f: File = File.new()
	if not f.file_exists(path):
		if f.open(path, File.WRITE) == OK:
			f.close()
	if f.open(path, File.READ_WRITE) == OK:
		f.seek_end()
		f.store_string(line + "\n")
		f.close()

const TICK_RATE_HZ: float = 20.0
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--mp-shot="):
			_shot_every = int(a.substr(10))
var anti_cheat: ServerAntiCheat = ServerAntiCheat.new()
var _tick_accum: float = 0.0
var _last_positions: Dictionary = {}     # server side: peer_id -> last accepted pos
var _avatars: Dictionary = {}            # peer_id -> Spatial
var _latest: Dictionary = {}             # peer_id -> {pos, rot_y}
var _logged: Dictionary = {}             # peer_id -> true once spawn logged
var _submits_sent: int = 0
var _accepts: int = 0
var _bcasts: int = 0
var _null_car: int = 0
var _frames: int = 0
var _accept_by_sender: Dictionary = {}
var _shot_every: int = 0     # dev: --mp-shot=<frames> saves the local view to /tmp/mpshot_*.png

func _player_car() -> Spatial:
	var p: Node = get_parent()
	return p.get("player_car") as Spatial if p != null else null

func _physics_process(delta: float) -> void:
	_frames += 1
	if _shot_every > 0 and not get_tree().is_network_server() and _frames % _shot_every == 0:
		var shot: Image = get_viewport().get_texture().get_data()
		shot.flip_y()
		shot.save_png("/tmp/mpshot_%d.png" % _frames)
	if _frames % 60 == 1:
		var path: String = "/tmp/mp_host.txt" if get_tree().is_network_server() else "/tmp/mp_client.txt"
		var car0: Spatial = _player_car()
		var lpos: String = ""
		for k in _latest.keys():
			lpos += " %s=%s" % [str(k), str(_latest[k]["pos"])]
		_append_log(path, "%d frames=%d car=%s submits=%d accepts=%s bcasts=%d latest:%s" % [OS.get_ticks_msec(), _frames, str(car0 != null), _submits_sent, str(_accept_by_sender), _bcasts, lpos])
	if get_tree().network_peer == null:
		return
	_tick_accum += delta
	if _tick_accum < 1.0 / TICK_RATE_HZ:
		return
	_tick_accum = 0.0
	var car: Spatial = _player_car()
	if car == null or not (car is RigidBody):
		_null_car += 1
		return
	var vel: Vector3 = (car as RigidBody).linear_velocity
	var spd: float = float(car.get("speed_kmh"))
	var top: float = float(car.get("max_speed_kmh")) if car.get("max_speed_kmh") != null else 300.0
	if get_tree().is_network_server():
		_server_accept(1, car.global_transform.origin, car.rotation.y, vel, spd, top, delta)
	else:
		_submits_sent += 1
		rpc_unreliable_id(1, "submit_client_state", car.global_transform.origin, car.rotation.y, vel, spd, top, delta)
	# Interpolate avatars toward the newest state.
	for id in _avatars.keys():
		if not _latest.has(id):
			continue
		var a: Spatial = _avatars[id]
		if not is_instance_valid(a):
			continue
		var tgt: Dictionary = _latest[id]
		var t: Transform = a.global_transform
		t.origin = t.origin.linear_interpolate(tgt["pos"], clamp(10.0 * delta, 0.0, 1.0))
		var dy: float = fposmod(float(tgt["rot_y"]) - a.rotation.y + PI, TAU) - PI
		a.rotation.y += dy * clamp(10.0 * delta, 0.0, 1.0)
		a.global_transform = t

func _server_accept(sender_id: int, pos: Vector3, rot_y: float, vel: Vector3, speed_kmh: float, max_car_kmh: float, dt: float) -> void:
	_accepts += 1
	_accept_by_sender[sender_id] = int(_accept_by_sender.get(sender_id, 0)) + 1
	var prev_pos: Vector3 = _last_positions.get(sender_id, pos)
	var check: Dictionary = anti_cheat.validate_state(sender_id, prev_pos, pos, speed_kmh, max_car_kmh, dt)
	if check["valid"]:
		_last_positions[sender_id] = pos
		rpc_unreliable("_broadcast_state", sender_id, pos, rot_y, vel, OS.get_ticks_msec() / 1000.0)
		if sender_id != 1:
			# Puppet functions don't execute on the server, so apply the state
			# locally as well: the host player sees client avatars too.
			_broadcast_state(sender_id, pos, rot_y, vel, 0.0)
	elif sender_id != 1:
		rpc_id(sender_id, "_server_reconcile", prev_pos)

master func submit_client_state(pos: Vector3, rot_y: float, vel: Vector3, speed_kmh: float, max_car_kmh: float, dt: float) -> void:
	_server_accept(get_tree().get_rpc_sender_id(), pos, rot_y, vel, speed_kmh, max_car_kmh, dt)

puppet func _broadcast_state(peer_id: int, pos: Vector3, _rot_y: float, _vel: Vector3, _ts: float) -> void:
	_bcasts += 1
	if peer_id == get_tree().get_network_unique_id():
		return   # that's our own car coming back
	_latest[peer_id] = {"pos": pos, "rot_y": _rot_y}
	if not _avatars.has(peer_id) or not is_instance_valid(_avatars[peer_id]):
		_spawn_avatar(peer_id, pos, _rot_y)

func _spawn_avatar(peer_id: int, pos: Vector3, rot_y: float) -> void:
	var Roster = load("res://core/car_roster.gd")
	var paths: Array = Roster.paths()
	if paths.empty() or get_parent() == null:
		return
	var cd: CarData = load(str(paths[peer_id % paths.size()])) as CarData
	if cd == null:
		return
	var ps: PackedScene = Roster.model_scene(cd, true)
	if ps == null:
		return
	var m: Spatial = ps.instance() as Spatial
	if m == null:
		return
	m.name = "RemotePeer%d" % peer_id
	m.global_transform = Transform(Basis(Vector3.UP, rot_y), pos)
	# Remote players must not read as another red AI car: a blue marker orb
	# (palette blue #1E5AC8) floats over the avatar's roof.
	var mark: MeshInstance = MeshInstance.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.20
	sm.height = 0.40
	mark.mesh = sm
	var mm: SpatialMaterial = SpatialMaterial.new()
	mm.flags_unshaded = true
	mm.albedo_color = Color(0.12, 0.35, 0.78)
	mark.material_override = mm
	mark.translation = Vector3(0.0, 2.05, 0.0)
	m.add_child(mark)
	var halo: MeshInstance = MeshInstance.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.42
	hm.height = 0.84
	halo.mesh = hm
	var hmat: SpatialMaterial = SpatialMaterial.new()
	hmat.flags_unshaded = true
	hmat.flags_transparent = true
	hmat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	hmat.albedo_color = Color(0.12, 0.35, 0.78, 0.35)
	halo.material_override = hmat
	halo.translation = Vector3(0.0, 2.05, 0.0)
	m.add_child(halo)
	get_parent().add_child(m)
	_avatars[peer_id] = m
	if not _logged.has(peer_id):
		_logged[peer_id] = true
		var path: String = "/tmp/mp_host.txt" if get_tree().is_network_server() else "/tmp/mp_client.txt"
		_append_log(path, "%d avatar spawned for peer %d at %s" % [OS.get_ticks_msec(), peer_id, str(pos)])
puppet func _server_reconcile(_authoritative_pos: Vector3) -> void:
	pass

master func request_powerup_fire(powerup_id: String, forward: bool) -> void:
	var sender_id: int = get_tree().get_rpc_sender_id()
	rpc("_broadcast_powerup_fire", sender_id, powerup_id, forward)

puppet func _broadcast_powerup_fire(_peer_id: int, _powerup_id: String, _forward: bool) -> void:
	pass

master func report_takedown(victim_peer_id: int) -> void:
	var attacker_id: int = get_tree().get_rpc_sender_id()
	rpc("_broadcast_takedown", attacker_id, victim_peer_id)

puppet func _broadcast_takedown(_attacker_id: int, _victim_id: int) -> void:
	pass
