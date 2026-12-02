class_name RaceSync
extends Node

const TICK_RATE_HZ: float = 20.0
var _tick_accum: float = 0.0
var anti_cheat: ServerAntiCheat = ServerAntiCheat.new()
var _last_positions: Dictionary = {}

func _physics_process(delta: float) -> void:
	if get_tree().network_peer == null:
		return
	_tick_accum += delta
	if _tick_accum >= 1.0 / TICK_RATE_HZ:
		_tick_accum = 0.0

master func submit_client_state(pos: Vector3, rot_y: float, vel: Vector3, speed_kmh: float, max_car_kmh: float, dt: float) -> void:
	var sender_id: int = get_tree().get_rpc_sender_id()
	var prev_pos: Vector3 = _last_positions.get(sender_id, pos)
	var check: Dictionary = anti_cheat.validate_state(sender_id, prev_pos, pos, speed_kmh, max_car_kmh, dt)
	if check["valid"]:
		_last_positions[sender_id] = pos
		rpc_unreliable("_broadcast_state", sender_id, pos, rot_y, vel, OS.get_ticks_msec() / 1000.0)
	else:
		rpc_id(sender_id, "_server_reconcile", prev_pos)

puppet func _broadcast_state(_peer_id: int, _pos: Vector3, _rot_y: float, _vel: Vector3, _ts: float) -> void:
	pass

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
