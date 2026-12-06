class_name AIDriver
extends Node

export(int, 0, 2) var skill_level: int = 1
var vehicle: ArcadeVehicle
var curve: Curve3D
var lane_offset: float = 0.0
var _stuck_timer: float = 0.0
var _rubberband_mult: float = 1.0

func setup(v: ArcadeVehicle, track_curve: Curve3D, skill: int, lane: float) -> void:
	vehicle = v
	curve = track_curve
	skill_level = skill
	lane_offset = lane

func set_rubberband(delta_progress: float) -> void:
	# +/- 5% rubber-banding
	_rubberband_mult = clamp(1.0 + delta_progress * 0.05, 0.95, 1.05)

func _physics_process(delta: float) -> void:
	if vehicle == null or curve == null or not vehicle.controls_enabled or vehicle.is_wrecked:
		return

	var lookahead: float = lerp(18.0, 42.0, clamp(vehicle.speed_kmh / 280.0, 0.0, 1.0))
	var target_pt: Vector3 = RacingLineHelper.get_lookahead_point(curve, vehicle.global_transform.origin, lookahead)
	var far_pt: Vector3 = RacingLineHelper.get_lookahead_point(curve, vehicle.global_transform.origin, lookahead + 35.0)
	target_pt += vehicle.global_transform.basis.x * lane_offset

	var local_target: Vector3 = vehicle.global_transform.xform_inv(target_pt)
	var steer: float = clamp(atan2(local_target.x, -local_target.z) * 1.45, -1.0, 1.0)
	var turn_sharpness: float = abs((far_pt - target_pt).normalized().dot(vehicle.global_transform.basis.x))

	var skill_speed: float = (0.86 + skill_level * 0.07) * _rubberband_mult
	vehicle.steer_input = steer
	vehicle.throttle_input = clamp(skill_speed * (1.0 - turn_sharpness * 0.35), 0.35, 1.0)
	vehicle.brake_input = 0.55 if (turn_sharpness > 0.65 and vehicle.speed_kmh > 180.0) else 0.0
	vehicle.handbrake_input = (turn_sharpness > 0.55 and vehicle.speed_kmh > 130.0)

	# Smart nitro usage on straights
	if turn_sharpness < 0.2 and vehicle.nitro.state == NitroSystem.State.IDLE and vehicle.nitro.amount > 55.0:
		vehicle.nitro.on_nitro_pressed()

	_evaluate_combat_ai()

	# Anti-stuck recovery. A stopped car is first asked to reverse out under its own power, which is
	# what a driver would do. Only if that fails is it moved, and then to a point behind where it was
	# stuck rather than 5 m ahead of it, so it does not reappear inside the traffic it was racing with.
	if vehicle.speed_kmh < 8.0:
		_stuck_timer += delta
		if _stuck_timer > 1.0 and _stuck_timer <= 2.6:
			vehicle.throttle_input = -0.8
			vehicle.brake_input = 0.0
			vehicle.steer_input = -steer
		elif _stuck_timer > 3.0:
			_stuck_timer = 0.0
			var rlen: float = curve.get_baked_length()
			var nearest: float = curve.get_closest_offset(vehicle.global_transform.origin)
			var back: float = fmod(nearest - 6.0 + rlen, rlen)
			var p: Vector3 = curve.interpolate_baked(back)
			var ahead: Vector3 = curve.interpolate_baked(fmod(back + 5.0, rlen))
			vehicle.respawn_at(Transform(Utils.basis_looking_at((ahead - p).normalized()), p + Vector3(0, 0.5, 0)))
	else:
		_stuck_timer = 0.0


func _evaluate_combat_ai() -> void:
	if vehicle.inventory == null or vehicle.inventory.slots.empty():
		return
	var active_id: String = vehicle.inventory.get_active_id()
	if active_id == "shield" and vehicle.inventory.health < 0.75 * vehicle.inventory.max_health:
		vehicle.fire_active_powerup(true)
	elif active_id == "repair" and vehicle.inventory.health < 0.65 * vehicle.inventory.max_health:
		vehicle.fire_active_powerup(true)
	elif active_id == "mine":
		vehicle.fire_active_powerup(false)
	elif active_id in ["leader_strike", "boost", "homing_triple", "rapid_bolts", "radial_shockwave"]:
		vehicle.fire_active_powerup(true)
