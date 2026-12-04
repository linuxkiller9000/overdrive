extends "res://addons/gut/test.gd"

const SaveScript = preload("res://autoload/Save.gd")

func test_save_migration_v0_to_current() -> void:
	var legacy: Dictionary = {"version": 0, "credits": -50}
	var migrated: Dictionary = SaveScript.migrate_data(legacy)
	assert_eq(migrated["version"], SaveScript.CURRENT_VERSION)
	assert_eq(migrated["credits"], 0)
	assert_true(migrated["unlocked_cars"].has("vortex_rs"))
	assert_eq(migrated["car_paint"], "#D4AF37")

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

# Every swatch the customise screen offers must survive a save and a load. The migration
# once knew a different red and orange, so RED and ORANGE reset to gold on every launch.
func test_every_paint_swatch_survives_reload() -> void:
	for hex in ["#D4AF37", "#14161A", "#F2F2F2", "#D42A1E", "#E8761A", "#1E5AC8"]:
		var s = SaveScript.new()
		s.data = SaveScript.create_default_data()
		s.data["car_paint"] = hex
		var p: String = "user://test_paint.json"
		var b: String = "user://test_paint.bak"
		assert_eq(s.save_game(p, b), OK)
		var s2 = SaveScript.new()
		assert_eq(s2.load_game(p, b), OK)
		assert_eq(str(s2.data["car_paint"]).to_upper(), hex, "paint " + hex + " kept")

func _write_text(path: String, text: String) -> void:
	var f: File = File.new()
	f.open(path, File.WRITE)
	f.store_string(text)
	f.close()

# A save cut off mid-write must not cost progress, and must not poison the backup on the
# next save (the old code copied the broken file over the good backup).
func test_truncated_save_falls_back_and_keeps_good_backup() -> void:
	var p: String = "user://test_trunc.json"
	var b: String = "user://test_trunc.bak"
	var s = SaveScript.new()
	s.data = SaveScript.create_default_data()
	s.data["credits"] = 777
	assert_eq(s.save_game(p, b), OK)
	s.data["credits"] = 888
	assert_eq(s.save_game(p, b), OK)
	_write_text(p, "{\"version\": 3, \"credits\": 12")   # force-close mid-write
	var s2 = SaveScript.new()
	assert_eq(s2.load_game(p, b), OK)
	assert_eq(int(s2.data["credits"]), 777, "fell back to the backup")
	s2.data["credits"] = 999
	assert_eq(s2.save_game(p, b), OK)
	_write_text(p, "")   # and a second crash
	var s3 = SaveScript.new()
	assert_eq(s3.load_game(p, b), OK)
	assert_true(int(s3.data["credits"]) >= 777, "a second crash still loads a real save, not defaults")
