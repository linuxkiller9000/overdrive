extends "res://addons/gut/test.gd"

func test_split_screen_quality_scaling() -> void:
	assert_eq(SplitScreenManager.compute_scaled_preset(Settings.PRESET_HIGH, 2), Settings.PRESET_MEDIUM)
	assert_eq(SplitScreenManager.compute_scaled_preset(Settings.PRESET_HIGH, 4), Settings.PRESET_LOW)
	assert_eq(SplitScreenManager.compute_scaled_preset(Settings.PRESET_LOW, 2), Settings.PRESET_LOW)

func test_replay_ring_buffer_caps_memory() -> void:
	var rec: ReplayRecorder = ReplayRecorder.new()
	for i in range(ReplayRecorder.MAX_FRAMES + 50):
		rec.record_snapshot([], float(i) * 0.016)
	assert_eq(rec.get_frame_count(), ReplayRecorder.MAX_FRAMES)
	assert_false(rec.get_frame_at_ratio(0.5).empty())

func test_accessibility_settings_roundtrip() -> void:
	var s = load("res://autoload/Settings.gd").new()
	s.colorblind_mode = 2
	s.reduced_motion = true
	s.subtitles_enabled = false
	s.hud_scale = 1.25
	var d: Dictionary = s.to_dict()
	var s2 = load("res://autoload/Settings.gd").new()
	s2.from_dict(d)
	assert_eq(s2.colorblind_mode, 2)
	assert_true(s2.reduced_motion)
	assert_false(s2.subtitles_enabled)
	assert_almost_eq(s2.hud_scale, 1.25, 0.001)
