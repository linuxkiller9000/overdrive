extends "res://addons/gut/test.gd"
# Economy regression: the upgrade cost ladder and the rank maths that the
# garage and career screens will both read. Read-only, it never touches the save.

func test_upgrade_cost_ladder() -> void:
	var last: int = 0
	for stage in range(Progression.MAX_UPGRADE_STAGE):
		var c: int = Progression.get_upgrade_cost(stage)
		assert_gt(float(c), float(last), "cost rises at stage %d" % stage)
		last = c
	assert_eq(Progression.get_upgrade_cost(Progression.MAX_UPGRADE_STAGE), -1, "no cost past the last stage")

func test_effective_rank_adds_rank_per_stage() -> void:
	var car: CarData = load("res://data/cars/vortex_rs.tres") as CarData
	assert_not_null(car, "starter car loads")
	if car == null:
		return
	var stages: int = 0
	for k in Progression.TUNING_KEYS:
		stages += Progression.get_upgrade_stage(car.id, k)
	assert_eq(Progression.get_effective_rank(car), car.rank + stages * Progression.RANK_PER_STAGE,
		"rank = base rank + RANK_PER_STAGE per installed stage")

func test_car_roster_is_complete() -> void:
	var dir := Directory.new()
	assert_eq(dir.open("res://data/cars"), OK, "data/cars opens")
	dir.list_dir_begin(true, true)
	var f: String = dir.get_next()
	var count: int = 0
	while f != "":
		if f.ends_with(".tres"):
			count += 1
			var car: CarData = load("res://data/cars/" + f) as CarData
			assert_not_null(car, "%s loads as CarData" % f)
			if car != null:
				assert_eq(car.id, f.get_basename(), "%s id matches its filename" % f)
				assert_gt(car.top_speed_kmh, 100.0, "%s has a top speed" % f)
				assert_gt(car.max_hull, 0.0, "%s has a hull" % f)
		f = dir.get_next()
	dir.list_dir_end()
	assert_gt(float(count), 29.0, "at least 30 cars in the roster")

func test_underdog_bonus_scales_with_rank_gap() -> void:
	Save.data = Save.create_default_data()
	Game.selected_car_path = "res://data/cars/vortex_rs.tres"
	var car: CarData = load(Game.selected_car_path) as CarData
	var mine: int = Progression.get_effective_rank(car)
	assert_eq(Progression.underdog_multiplier("ch1_01"), 1.0, "no bonus when the car outranks the event")
	var top: String = "ch4_06"
	if ResourceLoader.exists("res://data/events/%s.tres" % top):
		var rec: int = int(load("res://data/events/%s.tres" % top).recommended_rank)
		var want: float = 1.25 if mine + 300 <= rec else (1.10 if mine + 120 <= rec else 1.0)
		assert_eq(Progression.underdog_multiplier(top), want, "top event pays the under-rank bonus")
	var before: int = Progression.get_credits()
	var r: Dictionary = Progression.award_race_rewards(6, 0, 0, "ch1_01")
	assert_eq(r["underdog"], 1.0, "payout carries the multiplier")
	assert_eq(Progression.get_credits() - before, int(r["credits"]), "credits added match the award")
