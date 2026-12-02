extends "res://addons/gut/test.gd"

func test_normal_perfect_and_shockwave_states() -> void:
	var data: CarData = load("res://data/cars/vortex_rs.tres") as CarData
	var n: NitroSystem = NitroSystem.new()
	n.configure(data)

	# Normal -> Perfect inside window (45%..72%)
	n.amount = 60.0
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL)
	assert_true(n.is_in_perfect_window())
	n.step(0.4, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.PERFECT)

	# Full bar double tap -> Shockwave
	n.state = NitroSystem.State.IDLE
	n.amount = 100.0
	n.step(0.5, data)
	n.on_nitro_pressed()
	n.step(0.1, data)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.SHOCKWAVE)
