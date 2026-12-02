class_name DriftController
extends Node

const MIN_DRIFT_SPEED_KMH: float = 60.0

var is_drifting: bool = false
var drift_dir: float = 0.0
var drift_angle: float = 0.0
var drift_duration: float = 0.0

func update_drift(delta: float, speed_kmh: float, steer_input: float, handbrake: bool, brake_just_pressed: bool, grounded: bool) -> float:
	if not grounded or speed_kmh < MIN_DRIFT_SPEED_KMH * 0.7:
		is_drifting = false
		drift_angle = lerp(drift_angle, 0.0, clamp(delta * 8.0, 0.0, 1.0))
		drift_duration = 0.0
		return 0.0

	if not is_drifting:
		if speed_kmh >= MIN_DRIFT_SPEED_KMH and abs(steer_input) > 0.25 and (handbrake or brake_just_pressed):
			is_drifting = true
			drift_dir = sign(steer_input)
			drift_duration = 0.0
	else:
		drift_duration += delta
		# Clean exit when steering strongly opposite or releasing throttle at low angle
		if not handbrake and sign(steer_input) == -drift_dir and abs(steer_input) > 0.75 and drift_duration > 0.45:
			is_drifting = false

	var target_angle: float = (drift_dir * 0.45 + steer_input * 0.22) if is_drifting else 0.0
	drift_angle = lerp(drift_angle, target_angle, clamp(delta * 6.5, 0.0, 1.0))
	return (16.0 * delta) if is_drifting else 0.0
