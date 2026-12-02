extends "res://addons/gut/test.gd"

func test_blueprint_unlock_and_stage_upgrades() -> void:
	Save.data = Save.create_default_data()
	Save.data["credits"] = 10000
	assert_false(Progression.is_car_unlocked("cobalt_zx"))
	var unlocked: bool = Progression.add_blueprints("cobalt_zx", 6, 10)
	assert_true(unlocked)
	assert_true(Progression.is_car_unlocked("cobalt_zx"))

	var car: CarData = load("res://data/cars/vortex_rs.tres") as CarData
	var base_rank: int = Progression.get_effective_rank(car)
	assert_true(Progression.purchase_upgrade("vortex_rs", "top_speed"))
	assert_eq(Progression.get_upgrade_stage("vortex_rs", "top_speed"), 1)
	assert_eq(Progression.get_effective_rank(car), base_rank + Progression.RANK_PER_STAGE)
