extends "res://addons/gut/test.gd"
# Nitro window regression: the PERFECT window edges, the refund, the shockwave
# preconditions, the cooldown and the charge clamp.

var data: CarData

func before_each() -> void:
	data = load("res://data/cars/vortex_rs.tres") as CarData
	assert_not_null(data)

func _nitro(amount: float) -> NitroSystem:
	var n := NitroSystem.new()
	n.configure(data)
	n.amount = amount
	return n

func test_perfect_window_edges() -> void:
	var n := _nitro(60.0)
	n.on_nitro_pressed()
	n.step(NitroSystem.WIN_START - 0.02, data)
	assert_false(n.is_in_perfect_window(), "window shut just before WIN_START")
	n.step(0.04, data)
	assert_true(n.is_in_perfect_window(), "window open just after WIN_START")
	n.step(NitroSystem.WIN_END - NitroSystem.WIN_START, data)
	assert_false(n.is_in_perfect_window(), "window shut past WIN_END")

func test_perfect_refunds_and_never_repeats() -> void:
	var n := _nitro(60.0)
	n.on_nitro_pressed()
	n.step(0.8, data)
	var before: float = n.amount
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.PERFECT, "tap in window = PERFECT")
	assert_almost_eq(n.amount, min(n.capacity, before + NitroSystem.PERFECT_REFUND), 0.01, "perfect refunds charge")
	n.step(0.2, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.PERFECT, "a second perfect tap in the same burn does nothing new")

func test_perfect_drains_slower_than_normal() -> void:
	var p := _nitro(100.0)
	p.on_nitro_pressed()
	p.step(0.8, data)
	p.on_nitro_pressed()
	var norm := _nitro(100.0)
	norm.on_nitro_pressed()
	norm.step(0.8, data)
	var p0: float = p.amount
	var n0: float = norm.amount
	p.step(0.4, data)
	norm.step(0.4, data)
	assert_lt(p0 - p.amount, n0 - norm.amount, "PERFECT drains slower than NORMAL")

func test_tap_outside_window_is_ignored() -> void:
	var n := _nitro(60.0)
	n.on_nitro_pressed()
	n.step(0.3, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL, "early second tap keeps NORMAL")
	assert_eq(n.state, NitroSystem.State.NORMAL, "no state change")

func test_shockwave_needs_a_full_bar() -> void:
	var n := _nitro(60.0)
	n.on_nitro_pressed()
	n.step(0.1, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL, "60% bar cannot shockwave")
	var f := _nitro(100.0)
	f.on_nitro_pressed()
	f.step(0.1, data)
	assert_eq(f.on_nitro_pressed(), NitroSystem.State.SHOCKWAVE, "full bar double tap = SHOCKWAVE")
	assert_almost_eq(f.amount, f.capacity, 0.01, "shockwave starts from a full bar")

func test_cannot_start_below_min_start() -> void:
	var n := _nitro(NitroSystem.MIN_START - 1.0)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.IDLE, "below MIN_START nothing happens")

func test_cooldown_blocks_restart() -> void:
	var n := _nitro(20.0)
	n.on_nitro_pressed()
	for i in range(62):
		n.step(1.0 / 60.0, data)
	assert_eq(n.state, NitroSystem.State.IDLE, "empty bar returns to IDLE")
	n.amount = 50.0
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.IDLE, "cooldown blocks an instant restart")
	n.step(NitroSystem.COOLDOWN + 0.02, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL, "tap accepted after the cooldown")

func test_add_nitro_clamps_to_capacity() -> void:
	var n := _nitro(50.0)
	n.add_nitro(1000.0, "test")
	assert_almost_eq(n.amount, n.capacity, 0.01, "charge clamps at capacity")
	n.add_nitro(-40.0)
	assert_almost_eq(n.amount, n.capacity, 0.01, "negative gain is ignored")
