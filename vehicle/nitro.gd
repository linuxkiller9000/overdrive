class_name NitroSystem
extends Node

enum State { IDLE, NORMAL, PERFECT, SHOCKWAVE }

const PERFECT_WINDOW_START: float = 0.45
const PERFECT_WINDOW_END: float = 0.72
const DOUBLE_TAP_WINDOW: float = 0.32

var state: int = State.IDLE
var amount: float = 35.0
var capacity: float = 100.0
var _last_tap_time: float = -10.0
var _time_now: float = 0.0

func configure(car_data: CarData) -> void:
	capacity = car_data.nitro_capacity
	amount = min(amount, capacity)

func add_nitro(delta_amount: float) -> void:
	amount = clamp(amount + max(0.0, delta_amount), 0.0, capacity)

func is_in_perfect_window() -> bool:
	var ratio: float = amount / max(1.0, capacity)
	return state == State.NORMAL and ratio >= PERFECT_WINDOW_START and ratio <= PERFECT_WINDOW_END

func on_nitro_pressed() -> int:
	var since_last: float = _time_now - _last_tap_time
	_last_tap_time = _time_now

	# Double tap with full bar -> Shockwave
	if since_last <= DOUBLE_TAP_WINDOW and amount >= capacity * 0.98:
		state = State.SHOCKWAVE
		return state

	# Second tap inside blue Perfect window -> Perfect Nitro
	if is_in_perfect_window():
		state = State.PERFECT
		return state

	# Toggle or start Normal nitro
	if state == State.IDLE and amount >= 8.0:
		state = State.NORMAL
	elif state != State.IDLE:
		state = State.IDLE
	return state

func step(delta: float, car_data: CarData) -> float:
	_time_now += delta
	if state == State.IDLE:
		return 1.0
	var drain_rate: float = 18.0
	var mult: float = car_data.nitro_normal_mult
	if state == State.PERFECT:
		drain_rate = 24.0
		mult = car_data.nitro_perfect_mult
	elif state == State.SHOCKWAVE:
		drain_rate = 34.0
		mult = car_data.nitro_shockwave_mult

	amount = max(0.0, amount - drain_rate * delta)
	if amount <= 0.01:
		state = State.IDLE
		return 1.0
	return mult
