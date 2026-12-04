extends "res://addons/gut/test.gd"
# Drift regression: start conditions, exit rules, nitro feed, chain multiplier.

const DT := 1.0 / 60.0

class StubCar:
	var drift = null

var d: DriftController

func before_each() -> void:
	d = DriftController.new()

func after_each() -> void:
	if is_instance_valid(d):
		d.free()

func _hold(ctrl: DriftController, frames: int, speed: float, steer: float, slip: float) -> void:
	for i in range(frames):
		ctrl.update_drift(DT, speed, steer, true, false, true, slip, 1.0)

func test_no_drift_below_keep_speed() -> void:
	var gain: float = d.update_drift(DT, 20.0, 0.9, true, false, true, -0.4, 1.0)
	assert_eq(gain, 0.0, "no gain under KEEP_SPEED")
	assert_false(d.is_drifting, "not drifting under KEEP_SPEED")

func test_handbrake_and_steer_starts_drift() -> void:
	d.update_drift(DT, 90.0, 0.8, true, false, true, -0.4, 1.0)
	assert_true(d.is_drifting, "handbrake + steer above MIN_DRIFT_SPEED starts a drift")
	assert_eq(d.drift_dir, 1.0, "drift direction follows steer")

func test_brake_tap_starts_drift() -> void:
	d.update_drift(DT, 90.0, -0.8, false, true, true, 0.4, 1.0)
	assert_true(d.is_drifting, "brake tap + steer starts a drift")
	assert_eq(d.drift_dir, -1.0, "left drift has dir -1")

func test_no_start_without_steer() -> void:
	d.update_drift(DT, 90.0, 0.1, true, false, true, 0.0, 1.0)
	assert_false(d.is_drifting, "handbrake alone does not start a drift")

func test_airborne_ends_drift() -> void:
	d.update_drift(DT, 90.0, 0.8, true, false, true, -0.4, 1.0)
	assert_true(d.is_drifting, "drift running")
	d.update_drift(DT, 90.0, 0.8, true, false, false, -0.4, 1.0)
	assert_false(d.is_drifting, "leaving the ground ends the drift")
	assert_true(d.exiting, "exit blend starts")

func test_gain_scales_with_slip() -> void:
	var low := DriftController.new()
	var high := DriftController.new()
	var g_low: float = 0.0
	var g_high: float = 0.0
	for i in range(30):
		g_low += low.update_drift(DT, 100.0, 0.8, true, false, true, -0.05, 1.0)
		g_high += high.update_drift(DT, 100.0, 0.8, true, false, true, -0.50, 1.0)
	assert_gt(g_high, g_low, "bigger slip angle feeds more nitro")
	assert_gt(g_high, 0.0, "drifting feeds nitro")
	low.free()
	high.free()

func test_neutral_steer_exits_after_min_time() -> void:
	_hold(d, 40, 90.0, 0.8, -0.45)
	assert_true(d.is_drifting, "still drifting while steering into it")
	for i in range(32):
		d.update_drift(DT, 90.0, 0.0, false, false, true, -0.10, 1.0)
	assert_false(d.is_drifting, "releasing steer for >0.45s ends the drift")
	assert_true(d.exiting, "exit blend active")

func test_counter_steer_holds_the_slide() -> void:
	_hold(d, 40, 90.0, 0.8, -0.45)
	var angle_before: float = d.slip_target
	d.update_drift(DT, 90.0, -0.9, false, false, true, -0.45, 1.0)
	assert_true(d.is_drifting, "counter-steer holds the drift instead of ending it")
	assert_lt(d.slip_target, angle_before, "counter-steer tightens the angle")
	d.update_drift(DT, 90.0, -0.9, false, false, true, -1.2, 1.0)
	assert_false(d.is_drifting, "past the spin angle counter-steer gives the car back")

func test_power_step_starts_a_drift_without_the_brake() -> void:
	d.update_drift(DT, 110.0, 0.95, false, false, true, -0.1, 1.0)
	assert_true(d.is_drifting, "hard steer on power at speed steps the car out")

func test_grip_returns_after_exit() -> void:
	_hold(d, 40, 90.0, 0.8, -0.45)
	assert_gt(d.grip_blend, 0.5, "grip is released mid-drift")
	d.update_drift(DT, 90.0, 0.0, false, false, true, -0.05, 1.0)
	for i in range(40):
		d.update_drift(DT, 90.0, 0.0, false, false, true, -0.05, 1.0)
	assert_lt(d.grip_blend, 0.05, "grip blends back in after EXIT_BLEND")
	assert_false(d.exiting, "exit finished")

func test_assist_yaw_points_into_the_slide() -> void:
	_hold(d, 20, 90.0, 0.8, -0.45)
	assert_lt(d.assist_yaw(0.8), 0.0, "right drift asks for negative (right) yaw")
	var left := DriftController.new()
	for i in range(20):
		left.update_drift(DT, 90.0, -0.8, true, false, true, 0.45, 1.0)
	assert_gt(left.assist_yaw(-0.8), 0.0, "left drift asks for positive (left) yaw")
	left.free()

func test_chain_multiplier_grows_and_caps() -> void:
	var car := StubCar.new()
	var dc := DriftController.new()
	car.drift = dc
	var chain := DriftChain.new()
	for i in range(60):
		dc.update_drift(DT, 90.0, 0.8, true, false, true, -0.45, 1.0)
		chain.step(DT, car)
	assert_gt(chain.multiplier, 1.0, "chain multiplier grows while drifting")
	for i in range(60 * 12):
		dc.update_drift(DT, 90.0, 0.8, true, false, true, -0.45, 1.0)
		chain.step(DT, car)
	assert_almost_eq(chain.multiplier, DriftChain.MAX_MULTIPLIER, 0.01, "multiplier caps")
	dc.free()

func test_chain_resets_after_grace() -> void:
	var car := StubCar.new()
	var dc := DriftController.new()
	car.drift = dc
	var chain := DriftChain.new()
	for i in range(120):
		dc.update_drift(DT, 90.0, 0.8, true, false, true, -0.45, 1.0)
		chain.step(DT, car)
	var peak: float = chain.multiplier
	assert_gt(peak, 1.0, "built a chain")
	dc.update_drift(DT, 90.0, 0.8, false, false, false, 0.0, 1.0)
	for i in range(int(ceil(DriftChain.RESET_DELAY / DT)) + 4):
		dc.update_drift(DT, 90.0, 0.0, false, false, true, 0.0, 1.0)
		chain.step(DT, car)
	assert_almost_eq(chain.multiplier, DriftChain.MIN_MULTIPLIER, 0.01, "chain resets after the grace delay")
	dc.free()
