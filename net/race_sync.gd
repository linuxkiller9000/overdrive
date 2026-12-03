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
# class_name needs an editor import pass; preload the proxy script instead.
const REMOTE_BODY: Script = preload("res://net/remote_avatar_body.gd")
var _autofire: int = 0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--mp-shot="):
			_shot_every = int(a.substr(10))
		elif a.begins_with("--mp-autofire="):
			_autofire = int(a.substr(13))
	Events.connect("powerup_fired", self, "_on_local_powerup_fired")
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
	if _autofire > 0 and _frames % _autofire == 0:
		var acar: Spatial = _player_car()
		if acar != null and acar.has_method("fire_active_powerup"):
			if acar.inventory.slots.empty():
				acar.inventory.add_powerup("rapid_bolts")
			acar.inventory.active_index = 0
			var fired: String = acar.fire_active_powerup(true)
			_append_log(_log_path(), "%d autofire %s" % [OS.get_ticks_msec(), fired])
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
	var proxy = REMOTE_BODY.new()
	proxy.peer_id = peer_id
	proxy.sync = self
	var pcs: CollisionShape = CollisionShape.new()
	var pbox: BoxShape = BoxShape.new()
	pbox.extents = Vector3(0.95, 0.65, 2.2)
	pcs.shape = pbox
	proxy.add_child(pcs)
	proxy.translation = Vector3(0.0, 0.65, 0.0)
	m.add_child(proxy)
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

# --- player-vs-player combat over LAN ---
# The victim's own client resolves damage, so their shield, health and wreck
# rules apply exactly as they do in single player.

func forward_hit(peer_id: int, damage: float, powerup_id: String) -> void:
	if get_tree().network_peer == null:
		return
	_append_log(_log_path(), "%d hit on peer %d forwarded (%s %.0f)" % [OS.get_ticks_msec(), peer_id, powerup_id, damage])
	if get_tree().is_network_server():
		rpc_id(peer_id, "_apply_remote_hit", damage, powerup_id)
	else:
		rpc_id(1, "_report_hit_on_peer", peer_id, damage, powerup_id)

master func _report_hit_on_peer(target_peer: int, damage: float, powerup_id: String) -> void:
	if target_peer == 1:
		_apply_remote_hit(damage, powerup_id)
		return
	rpc_id(target_peer, "_apply_remote_hit", damage, powerup_id)

puppet func _apply_remote_hit(damage: float, powerup_id: String) -> void:
	var car: Spatial = _player_car()
	if car == null:
		return
	_append_log(_log_path(), "%d remote hit applied locally (%s %.0f) shield=%s" % [OS.get_ticks_msec(), powerup_id, damage, str(car.inventory.has_shield())])
	car.take_combat_hit(null, damage, powerup_id)

func _log_path() -> String:
	return "/tmp/mp_host.txt" if get_tree().is_network_server() else "/tmp/mp_client.txt"

func _on_local_powerup_fired(car, powerup_id, forward) -> void:
	if get_tree().network_peer == null:
		return
	_append_log(_log_path(), "%d powerup_fired signal: %s same_car=%s" % [OS.get_ticks_msec(), powerup_id, str(car == _player_car())])
	if car != _player_car():
		return
	if get_tree().is_network_server():
		rpc("_spawn_remote_fire", 1, powerup_id, forward)
	else:
		rpc_id(1, "_relay_remote_fire", powerup_id, forward)

master func _relay_remote_fire(powerup_id: String, forward: bool) -> void:
	var sender_id: int = get_tree().get_rpc_sender_id()
	# Puppet funcs never run on the server, so the host draws the peer's shot itself.
	_spawn_remote_fire(sender_id, powerup_id, forward)
	rpc("_spawn_remote_fire", sender_id, powerup_id, forward)

puppet func _spawn_remote_fire(peer_id: int, powerup_id: String, forward: bool) -> void:
	# Cosmetic on the far side: peers see the shot leave the avatar. Damage is
	# resolved by the victim's own client through forward_hit, not here.
	if not _avatars.has(peer_id) or not is_instance_valid(_avatars[peer_id]):
		return
	if not (powerup_id in ["rapid_bolts", "homing_triple", "mine", "radial_shockwave", "leader_strike"]):
		return
	var a: Spatial = _avatars[peer_id]
	var proj: CombatProjectile = CombatProjectile.new()
	proj.powerup_id = powerup_id
	proj.damage = 0.0
	proj.owner_car = _player_car()
	var dir: Vector3 = -a.global_transform.basis.z if forward else a.global_transform.basis.z
	proj.velocity = dir * 110.0
	proj.global_transform = Transform(a.global_transform.basis, a.global_transform.origin + dir * 3.5 + Vector3.UP * 0.8)
	get_parent().add_child(proj)
	_append_log(_log_path(), "%d remote fire shown from peer %d (%s)" % [OS.get_ticks_msec(), peer_id, powerup_id])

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
