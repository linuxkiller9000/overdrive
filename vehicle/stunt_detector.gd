class_name StuntDetector
extends Node

var airborne_time: float = 0.0
var max_air_height: float = 0.0
var accumulated_roll_deg: float = 0.0
var accumulated_yaw_deg: float = 0.0
var _was_airborne: bool = false
var _ground_y: float = 0.0

func step(delta: float, grounded: bool, current_y: float, local_ang_vel: Vector3) -> Array:
	var triggered: Array = []
	if not grounded:
		if not _was_airborne:
			_was_airborne = true
			airborne_time = 0.0
			max_air_height = 0.0
			accumulated_roll_deg = 0.0
			accumulated_yaw_deg = 0.0
			_ground_y = current_y
		airborne_time += delta
		max_air_height = max(max_air_height, current_y - _ground_y)
		accumulated_roll_deg += abs(rad2deg(local_ang_vel.z)) * delta
		accumulated_yaw_deg += abs(rad2deg(local_ang_vel.y)) * delta
	elif _was_airborne:
		_was_airborne = false
		if accumulated_roll_deg >= 270.0:
			var rolls: int = max(1, int(round(accumulated_roll_deg / 360.0)))
			triggered.append({"type": "BARREL ROLL", "value": rolls, "nitro": 28.0 * rolls})
		if accumulated_yaw_deg >= 280.0:
			triggered.append({"type": "360 FLAT SPIN", "value": 1, "nitro": 25.0})
		if airborne_time >= 1.15 or max_air_height >= 3.2:
			triggered.append({"type": "BIG AIR", "value": int(airborne_time * 10.0), "nitro": 18.0})
		airborne_time = 0.0
	return triggered

static func apply_wall_glance(velocity: Vector3, wall_normal: Vector3, retain_ratio: float = 0.90) -> Vector3:
	var speed: float = velocity.length()
	if speed <= 0.01:
		return velocity
	var vn: float = velocity.dot(wall_normal)
	if vn >= 0.0:
		return velocity
	var impact_cos: float = abs(vn) / speed
	# Shallow angle (< ~35 deg): remove normal component and preserve >= 85% speed
	if impact_cos <= 0.58:
		var tangent: Vector3 = velocity - wall_normal * vn
		if tangent.length() > 0.01:
			return tangent.normalized() * (speed * max(0.86, retain_ratio))
	return velocity - wall_normal * vn * 1.15
