class_name ServerAntiCheat
extends Reference

const SPEED_TOLERANCE_MULT: float = 1.15
const TELEPORT_TOLERANCE_MULT: float = 1.25
const MAX_STRIKES: int = 3

var strikes: Dictionary = {} # peer_id -> int

func validate_state(peer_id: int, prev_pos: Vector3, new_pos: Vector3, reported_speed_kmh: float, max_car_kmh: float, dt: float) -> Dictionary:
	var ceiling_kmh: float = max_car_kmh * 1.58 * SPEED_TOLERANCE_MULT
	var speed_ok: bool = reported_speed_kmh <= ceiling_kmh
	var max_step_m: float = (ceiling_kmh / 3.6) * max(0.016, dt) * TELEPORT_TOLERANCE_MULT + 2.0
	var dist_m: float = prev_pos.distance_to(new_pos)
	var pos_ok: bool = dist_m <= max_step_m

	if speed_ok and pos_ok:
		return {"valid": true, "reason": "", "strikes": int(strikes.get(peer_id, 0))}

	var count: int = int(strikes.get(peer_id, 0)) + 1
	strikes[peer_id] = count
	var reason: String = "speed_exceeded" if not speed_ok else "position_teleport"
	return {"valid": false, "reason": reason, "strikes": count, "kick": count >= MAX_STRIKES}
