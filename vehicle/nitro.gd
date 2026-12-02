class_name NitroSystem
extends Node
# Asphalt-style nitro.
#  - Bar fills from drift, near misses, airtime, takedowns and stunts (add_nitro with a reason).
#  - Tap = NORMAL burn. Burn time is tracked; a blue PERFECT window opens at WIN_START..WIN_END seconds
#    into the burn. A second tap inside it = PERFECT (stronger, drains slower, refunds PERFECT_REFUND).
#  - Double tap with a full bar = SHOCKWAVE (fixed length, empties the bar, blast pushes cars away).
#  - A tap outside the window while burning does nothing (no accidental cut-off).

signal gained(amount, reason)

enum State { IDLE, NORMAL, PERFECT, SHOCKWAVE }

const WIN_START: float = 0.70
const WIN_END: float = 1.30
const DOUBLE_TAP_WINDOW: float = 0.32
const MIN_START: float = 8.0
const PERFECT_REFUND: float = 18.0
const DRAIN_NORMAL: float = 20.0
const DRAIN_PERFECT: float = 13.0
const SHOCKWAVE_TIME: float = 2.2
const COOLDOWN: float = 0.35

var state: int = State.IDLE
var amount: float = 35.0
var capacity: float = 100.0
var burn_time: float = 0.0
var perfect_used: bool = false
var shock_pending: bool = false
var owner_car: Object = null
var _last_tap_time: float = -10.0
var _time_now: float = 0.0
var _started_full: bool = false
var _cooldown: float = 0.0

func configure(car_data: CarData) -> void:
	capacity = car_data.nitro_capacity
	amount = min(amount, capacity)

func add_nitro(delta_amount: float, reason: String = "") -> void:
	var before: float = amount
	amount = clamp(amount + max(0.0, delta_amount), 0.0, capacity)
	if reason != "" and amount > before:
		emit_signal("gained", amount - before, reason)

func ratio() -> float:
	return amount / max(1.0, capacity)

func is_in_perfect_window() -> bool:
	return state == State.NORMAL and not perfect_used and burn_time >= WIN_START and burn_time <= WIN_END

func on_nitro_pressed() -> int:
	var since_last: float = _time_now - _last_tap_time
	_last_tap_time = _time_now
	if state == State.NORMAL and since_last <= DOUBLE_TAP_WINDOW and _started_full and burn_time < DOUBLE_TAP_WINDOW + 0.05:
		state = State.SHOCKWAVE
		burn_time = 0.0
		amount = capacity
		shock_pending = true
		return state
	if is_in_perfect_window():
		state = State.PERFECT
		perfect_used = true
		amount = min(capacity, amount + PERFECT_REFUND)
		return state
	if state == State.IDLE and _cooldown <= 0.0 and amount >= MIN_START:
		state = State.NORMAL
		burn_time = 0.0
		perfect_used = false
		_started_full = amount >= capacity * 0.98
	return state

# Returns the speed/force multiplier for this frame.
func step(delta: float, car_data: CarData) -> float:
	_time_now += delta
	_cooldown = max(0.0, _cooldown - delta)
	if state == State.IDLE:
		return 1.0
	burn_time += delta
	var mult: float = car_data.nitro_normal_mult
	if state == State.PERFECT:
		amount -= DRAIN_PERFECT * delta
		mult = car_data.nitro_perfect_mult
	elif state == State.SHOCKWAVE:
		amount = max(0.0, capacity * (1.0 - burn_time / SHOCKWAVE_TIME))
		mult = car_data.nitro_shockwave_mult
		if burn_time >= SHOCKWAVE_TIME:
			amount = 0.0
	else:
		amount -= DRAIN_NORMAL * delta
	if amount <= 0.01:
		amount = 0.0
		state = State.IDLE
		_cooldown = COOLDOWN
		return 1.0
	return mult
