extends "res://addons/gut/test.gd"

func test_normal_perfect_and_shockwave_states() -> void:
	var data: CarData = load("res://data/cars/vortex_rs.tres") as CarData
	var n: NitroSystem = NitroSystem.new()
	n.configure(data)
	n.amount = 60.0
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL)
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.NORMAL)  # outside the window: ignored
	n.step(0.9, data)
	assert_true(n.is_in_perfect_window())
	assert_eq(n.on_nitro_pressed(), NitroSystem.State.PERFECT)
	var n2: NitroSystem = NitroSystem.new()
	n2.configure(data)
	n2.amount = 100.0
	n2.on_nitro_pressed()
	n2.step(0.1, data)
	assert_eq(n2.on_nitro_pressed(), NitroSystem.State.SHOCKWAVE)
