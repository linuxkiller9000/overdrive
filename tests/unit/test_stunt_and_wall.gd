extends "res://addons/gut/test.gd"

func test_barrel_roll_detection() -> void:
	var sd: StuntDetector = StuntDetector.new()
	for _i in range(60):
		sd.step(0.016, false, 4.0, Vector3(0.0, 0.0, deg2rad(380.0)))
	var events: Array = sd.step(0.016, true, 0.0, Vector3.ZERO)
	assert_gt(events.size(), 0)
	assert_eq(events[0]["type"], "BARREL ROLL")

func test_wall_glance_preserves_85_percent_speed() -> void:
	var v_in: Vector3 = Vector3(12.0, 0.0, -68.0) # ~250 km/h shallow angle against X wall
	var v_out: Vector3 = StuntDetector.apply_wall_glance(v_in, Vector3(-1.0, 0.0, 0.0), 0.90)
	assert_gt(v_out.length(), v_in.length() * 0.85)
