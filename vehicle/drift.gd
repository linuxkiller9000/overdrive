class_name DriftController
extends Node
# Assisted arcade drift.
#  Start: handbrake, or a brake tap, while steering above MIN_DRIFT_SPEED_KMH.
#  Hold: the car steers itself toward a target slip angle (more with steering into the drift, less
#        with counter-steer), so holding steer + throttle keeps a stable slide.
#  Exit: steer released/opposite (after a short minimum), speed too low, or slip angle gone.
#        Grip fades back in over EXIT_BLEND so the car straightens without snapping.
#  Feeds nitro: rate grows with slip angle and speed.

const MIN_DRIFT_SPEED_KMH: float = 45.0
const KEEP_SPEED_KMH: float = 30.0
const SLIP_BASE: float = 0.62     # target slip angle in rad (about 35 deg)
const MIN_DRIFT_TIME: float = 0.3
const EXIT_BLEND: float = 0.55
const NEUTRAL_EXIT_TIME: float = 0.45
const COUNTER_HOLD: float = 0.35  # counter-steer tightens the angle instead of ending it
const SPIN_ANGLE: float = 1.00    # past this, even counter-steer gives the car back

var is_drifting: bool = false
var exiting: bool = false
var drift_dir: float = 0.0
var drift_angle: float = 0.0   # signed, for the camera
var drift_duration: float = 0.0
var slip_d: float = 0.0        # slip angle toward the drift side, rad
var slip_target: float = SLIP_BASE
var grip_blend: float = 0.0    # 0 = full grip, 1 = full drift slide
var total_gain: float = 0.0
var _neutral_t: float = 0.0
var _exit_t: float = 0.0

func update_drift(delta: float, speed_kmh: float, steer_input: float, handbrake: bool, brake_just_pressed: bool, grounded: bool, slip_signed: float = 0.0, throttle: float = 1.0) -> float:
	# slip_signed: atan2(lateral, forward) of the velocity in car space; positive = sliding to the car's right.
	if not grounded or speed_kmh < KEEP_SPEED_KMH:
		_end(delta)
		return 0.0

	if not is_drifting:
		# Three ways in: handbrake, a brake tap, or a hard steering input on power at
		# speed (the arcade way - the car steps out without touching the brake).
		var power_step: bool = speed_kmh > 70.0 and abs(steer_input) > 0.85 and throttle > 0.6
		if speed_kmh >= MIN_DRIFT_SPEED_KMH and abs(steer_input) > 0.25 and (handbrake or brake_just_pressed or power_step):
			is_drifting = true
			exiting = false
			drift_dir = sign(steer_input)
			drift_duration = 0.0
			_neutral_t = 0.0
			total_gain = 0.0
	if is_drifting:
		drift_duration += delta
		# a right drift slides the velocity to the car's left, so slip_signed is negative
		slip_d = -slip_signed * drift_dir
		var into: float = steer_input * drift_dir
		slip_target = clamp(SLIP_BASE + into * 0.35 - (0.12 if throttle < 0.3 else 0.0), 0.22, 0.95)
		if abs(steer_input) < 0.15 and not handbrake:
			_neutral_t += delta
		else:
			_neutral_t = 0.0
		# Counter-steer HOLDS the slide (it only tightens the angle through slip_target);
		# the drift ends when the wheel is let go, the slide dies, or the car is past
		# the point of no return.
		var spinning: bool = slip_d > SPIN_ANGLE and into < -0.5
		if drift_duration > MIN_DRIFT_TIME and not handbrake and (_neutral_t > NEUTRAL_EXIT_TIME or slip_d < 0.06 or spinning):
			is_drifting = false
			exiting = true
			_exit_t = 0.0
	if is_drifting:
		grip_blend = lerp(grip_blend, 1.0, clamp(delta * 9.0, 0.0, 1.0))
	else:
		_end(delta)
	drift_angle = lerp(drift_angle, drift_dir * clamp(slip_d, 0.0, 0.7) * 0.9 if (is_drifting or exiting) else 0.0, clamp(delta * 6.0, 0.0, 1.0))
	if not is_drifting:
		return 0.0
	var quality: float = clamp(slip_d / SLIP_BASE, 0.0, 1.2)
	var rate: float = (6.0 + 20.0 * quality) * clamp(speed_kmh / 120.0, 0.5, 1.4)
	total_gain += rate * delta
	return rate * delta

func _end(delta: float) -> void:
	if is_drifting:
		is_drifting = false
		exiting = true
		_exit_t = 0.0
	if exiting:
		_exit_t += delta
		if _exit_t >= EXIT_BLEND:
			exiting = false
	grip_blend = lerp(grip_blend, 0.0, clamp(delta * (1.0 / EXIT_BLEND) * 3.0, 0.0, 1.0))
	if not exiting and grip_blend < 0.02:
		grip_blend = 0.0
		drift_duration = 0.0
		drift_angle = lerp(drift_angle, 0.0, clamp(delta * 8.0, 0.0, 1.0))

# Yaw rate (rad/s, Godot: positive = turn left) the assist wants while drifting or exiting.
func assist_yaw(steer_input: float) -> float:
	if is_drifting:
		return -drift_dir * clamp(1.4 + 4.2 * (slip_target - slip_d), -2.8, 3.6)
	if exiting:
		# swing the nose back toward the velocity direction
		return drift_dir * clamp(3.0 * slip_d, 0.0, 2.5) - steer_input * 1.2
	return 0.0
