extends Node
# Touch driving state, written by the race-HUD touch overlay (ui/hud/touch_controls.gd)
# and read by the player vehicle as an OR over the keyboard/gamepad actions, so touch
# never blocks the other controllers. Seat 1 only.

var throttle: float = 0.0
var brake: float = 0.0
var steer: float = 0.0
var handbrake: bool = false

var _brake_press: bool = false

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
	handbrake = false
	_brake_press = false
