extends "res://addons/gut/test.gd"

func test_roster_has_30_plus_cars_and_class_s() -> void:
	var dir: Directory = Directory.new()
	assert_eq(dir.open("res://data/cars"), OK)
	dir.list_dir_begin(true, true)
	var count: int = 0
	var has_s: bool = false
	var fn: String = dir.get_next()
	while fn != "":
		if fn.ends_with(".tres"):
			count += 1
			var c: CarData = load("res://data/cars/" + fn) as CarData
			if c != null and c.car_class == "S":
				has_s = true
		fn = dir.get_next()
	assert_true(count >= 30)
	assert_true(has_s)

func test_track_routes_at_least_18() -> void:
	var dir: Directory = Directory.new()
	assert_eq(dir.open("res://data/tracks"), OK)
	dir.list_dir_begin(true, true)
	var count: int = 0
	var fn: String = dir.get_next()
	while fn != "":
		if fn.ends_with(".tres"):
			count += 1
		fn = dir.get_next()
	assert_true(count >= 18)
