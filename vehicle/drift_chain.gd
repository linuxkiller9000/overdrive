class_name DriftChain
extends Node

const MIN_MULTIPLIER: float = 1.0
const MAX_MULTIPLIER: float = 5.0
const GAIN_PER_SEC: float = 0.5
const RESET_DELAY: float = 1.5

var multiplier: float = MIN_MULTIPLIER
var _grace_timer: float = 0.0
var _last_emitted: float = MIN_MULTIPLIER

func step(delta: float, car) -> void:
	if car == null or car.drift == null:
		return
	var drift: DriftController = car.drift
	if drift.is_drifting:
		_grace_timer = RESET_DELAY
		multiplier = clamp(MIN_MULTIPLIER + drift.drift_duration * GAIN_PER_SEC, MIN_MULTIPLIER, MAX_MULTIPLIER)
	elif multiplier > MIN_MULTIPLIER:
		_grace_timer -= delta
		if _grace_timer <= 0.0:
			multiplier = MIN_MULTIPLIER
	if abs(multiplier - _last_emitted) >= 0.01:
		_last_emitted = multiplier
		Events.emit_signal("drift_chain_changed", car, multiplier)
