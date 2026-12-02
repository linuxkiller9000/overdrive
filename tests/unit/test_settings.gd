extends "res://addons/gut/test.gd"

const SettingsScript = preload("res://autoload/Settings.gd")

func test_settings_dict_roundtrip() -> void:
	var st = SettingsScript.new()
	st.quality_preset = SettingsScript.PRESET_HIGH
	st.vsync = false
	st.assist_mode = true
	st.steering_deadzone = 0.22
	var d: Dictionary = st.to_dict()

	var st2 = SettingsScript.new()
	st2.from_dict(d)
	assert_eq(st2.quality_preset, SettingsScript.PRESET_HIGH)
	assert_eq(st2.vsync, false)
	assert_eq(st2.assist_mode, true)
	assert_almost_eq(st2.steering_deadzone, 0.22, 0.001)
