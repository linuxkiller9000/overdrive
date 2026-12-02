extends "res://addons/gut/test.gd"

const SaveScript = preload("res://autoload/Save.gd")

func test_save_migration_v0_to_current() -> void:
	var legacy: Dictionary = {"version": 0, "credits": -50}
	var migrated: Dictionary = SaveScript.migrate_data(legacy)
	assert_eq(migrated["version"], SaveScript.CURRENT_VERSION)
	assert_eq(migrated["credits"], 0)
	assert_true(migrated["unlocked_cars"].has("vortex_rs"))
	assert_eq(migrated["car_paint"], "#00E5FF")

func test_save_roundtrip_and_backup() -> void:
	var s = SaveScript.new()
	s.data = SaveScript.create_default_data()
	s.data["credits"] = 12345
	var p: String = "user://test_save_rt.json"
	var b: String = "user://test_save_rt.bak"
	assert_eq(s.save_game(p, b), OK)
	s.data["credits"] = 99999
	assert_eq(s.save_game(p, b), OK)
	var s2 = SaveScript.new()
	assert_eq(s2.load_game(p, b), OK)
	assert_eq(int(s2.data["credits"]), 99999)
