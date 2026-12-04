extends Node
# Touch driving state, written by the race-HUD touch overlay (ui/hud/touch_controls.gd)
# and read by the player vehicle as an OR over the keyboard/gamepad actions, so touch
# never blocks the other controllers. Seat 1 only.
#
# The overlay is digital (a thumb is either on a zone or not), so the analog feel is
# made here: steering and pedals ramp toward their target instead of snapping, which
# is what made the car feel twitchy on a phone compared with a pad.

const STEER_UP: float = 7.0      # full lock in ~0.14 s
const STEER_DOWN: float = 11.0   # back to centre faster than it went out
const PEDAL_UP: float = 6.5
const PEDAL_DOWN: float = 9.0

var throttle: float = 0.0
var brake: float = 0.0
var steer: float = 0.0
var handbrake: bool = false

var throttle_target: float = 0.0
var brake_target: float = 0.0
var steer_target: float = 0.0

var _brake_press: bool = false

func _process(delta: float) -> void:
	var auto_gas: bool = Settings.touch_auto_throttle and brake_target <= 0.01
	var t_thr: float = 1.0 if auto_gas else throttle_target
	throttle = _toward(throttle, t_thr, (PEDAL_UP if t_thr > throttle else PEDAL_DOWN) * delta)
	brake = _toward(brake, brake_target, (PEDAL_UP if brake_target > brake else PEDAL_DOWN) * delta)
	steer = _toward(steer, steer_target, (STEER_UP if abs(steer_target) > abs(steer) else STEER_DOWN) * delta)

func _toward(current: float, target: float, step: float) -> float:
	if abs(target - current) <= step:
		return target
	return current + sign(target - current) * step

func note_brake_press() -> void:
	_brake_press = true

func consume_brake_press() -> bool:
	var p: bool = _brake_press
	_brake_press = false
	return p

func reset() -> void:
	throttle = 0.0
	brake = 0.0
	steer = 0.0
	throttle_target = 0.0
	brake_target = 0.0
	steer_target = 0.0
	handbrake = false
	_brake_press = false
