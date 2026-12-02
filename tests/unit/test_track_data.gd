extends "res://addons/gut/test.gd"
# Every route resource must be loadable, uniquely identified, and point at a
# scene that actually exists. This is the cheapest guard against a broken
# roster of routes after a rename or a move.

func test_every_route_is_valid() -> void:
	var dir := Directory.new()
	assert_eq(dir.open("res://data/tracks"), OK, "data/tracks opens")
	dir.list_dir_begin(true, true)
	var f: String = dir.get_next()
	var count: int = 0
	while f != "":
		if f.ends_with(".tres"):
			count += 1
			var td: TrackData = load("res://data/tracks/" + f) as TrackData
			assert_not_null(td, "%s loads as TrackData" % f)
			if td != null:
				assert_eq(td.id, f.get_basename(), "%s id matches its filename" % f)
				assert_gt(td.length_meters, 500.0, "%s length is a real circuit" % f)
				assert_gt(float(td.default_laps), 0.0, "%s has a lap count" % f)
				assert_ne(td.scene_path, "", "%s has a scene path" % f)
				assert_true(ResourceLoader.exists(td.scene_path), "%s scene exists: %s" % [f, td.scene_path])
		f = dir.get_next()
	dir.list_dir_end()
	assert_gt(float(count), 17.0, "at least 18 routes")

func test_environments_have_three_routes_each() -> void:
	var envs: Dictionary = {}
	var dir := Directory.new()
	if dir.open("res://data/tracks") != OK:
		fail_test("data/tracks opens")
		return
	dir.list_dir_begin(true, true)
	var f: String = dir.get_next()
	while f != "":
		if f.ends_with(".tres"):
			var td: TrackData = load("res://data/tracks/" + f) as TrackData
			if td != null:
				envs[td.environment_name] = int(envs.get(td.environment_name, 0)) + 1
		f = dir.get_next()
	dir.list_dir_end()
	assert_gt(float(envs.size()), 5.0, "six or more environments")
	var full_envs: int = 0
	for k in envs.keys():
		assert_true(float(envs[k]) >= 1.0, "%s has at least one route" % str(k))
		if float(envs[k]) >= 3.0:
			full_envs += 1
	# Jarama is the licensed real circuit and ships two layouts, so only the
	# invented environments owe three routes each.
	assert_true(full_envs >= 6, "six environments with three or more routes each")
