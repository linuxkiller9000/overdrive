extends "res://addons/gut/test.gd"

const ModeCtl = preload("res://race/mode_controller.gd")
# The arcade modes: Elimination, Knockdown, Infected, Time Attack, Gate Drift.

func _ev(mode: String, target: int = 0, seconds: float = 0.0) -> EventData:
	var e: EventData = EventData.new()
	e.mode = mode
	e.mode_target = target
	e.mode_seconds = seconds
	e.laps = 2
	return e

func test_defaults_per_mode() -> void:
	assert_eq(ModeCtl.default_target("Knockdown"), 3)
	assert_eq(ModeCtl.default_target("Gate Drift"), 6000)
	assert_eq(ModeCtl.default_target("Elimination"), 0)
	assert_eq(ModeCtl.default_seconds("Knockdown"), 120.0)
	assert_eq(ModeCtl.default_seconds("Infected"), 75.0)
	assert_eq(ModeCtl.default_seconds("Gate Drift"), 90.0)

func test_setup_reads_the_event() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Knockdown"))
	assert_true(c.active)
	assert_eq(c.mode, "Knockdown")
	assert_eq(c.target, 3)
	assert_eq(c.time_left, 120.0)
	c.setup(null, _ev("Knockdown", 5, 40.0))
	assert_eq(c.target, 5)
	assert_eq(c.time_left, 40.0)
	c.free()

func test_classic_and_unknown_modes_stay_off() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Classic"))
	assert_false(c.active)
	c.setup(null, null)
	assert_false(c.active)
	assert_eq(c.readout()["line"], "")
	c.free()

func test_lap_races_versus_clock_races() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Time Attack"))
	assert_true(c.uses_laps())
	assert_eq(c.par_time, 110.0)   # 2 laps x 55 s
	c.setup(null, _ev("Elimination"))
	assert_false(c.uses_laps())
	c.setup(null, _ev("Infected"))
	assert_false(c.uses_laps())
	c.free()

func test_drift_points_only_while_sliding() -> void:
	assert_eq(ModeCtl.drift_points(180.0, false, 0.05), 0)
	var slow: int = ModeCtl.drift_points(80.0, true, 0.05)
	var fast: int = ModeCtl.drift_points(200.0, true, 0.05)
	assert_gt(slow, 0)
	assert_gt(fast, slow)

func test_infection_spreads_and_marks() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Infected"))
	var a: Node = Node.new()
	var b: Node = Node.new()
	c.infect(a)
	assert_true(c.is_infected(a))
	assert_false(c.is_infected(b))
	c.infect(a)
	assert_eq(c.infected.size(), 1)
	a.free()
	b.free()
	c.free()

func test_clock_format() -> void:
	var c = ModeCtl.new()
	assert_eq(c.clock(65.5), "01:05.50")
	assert_eq(c.clock(-3.0), "00:00.00")
	c.free()

func test_readout_per_mode() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Elimination"))
	assert_true(str(c.readout()["line"]).begins_with("NEXT OUT"))
	c.setup(null, _ev("Knockdown", 3, 30.0))
	assert_eq(str(c.readout()["line"]), "TAKEDOWNS 0 / 3")
	c.setup(null, _ev("Gate Drift"))
	c.score = 2500
	assert_eq(str(c.readout()["line"]), "SCORE 2500")
	c.setup(null, _ev("Time Attack"))
	c.elapsed = 12.25
	assert_eq(str(c.readout()["line"]), "00:12.25")
	c.free()

func test_result_extra_carries_mode_numbers() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Gate Drift"))
	c.score = 4200
	c.gates = 3
	var r: Dictionary = c.result_extra()
	assert_eq(r["mode"], "Gate Drift")
	assert_eq(r["mode_score"], 4200)
	assert_eq(r["mode_gates"], 3)
	assert_eq(r["mode_target"], 6000)
	c.free()

func test_gate_drift_scoring_accumulates() -> void:
	var c = ModeCtl.new()
	c.setup(null, _ev("Gate Drift"))
	c.add_drift_score(120.0, true, 0.5)
	assert_gt(c.score, 0)
	var before: int = c.score
	c.add_drift_score(120.0, false, 0.5)
	assert_eq(c.score, before)   # no slide, no points
	assert_eq(str(c.readout()["line"]), "SCORE %d" % before)
	c.free()
