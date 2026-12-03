extends "res://addons/gut/test.gd"
# SFX pass 2: engine mix behaviour that can be checked without a sound device.

const VehicleAudioScript = preload("res://vehicle/vehicle_audio.gd")

func test_engine_goes_quiet_on_wreck_and_comes_back() -> void:
	var va: Spatial = VehicleAudioScript.new()
	add_child(va)
	yield(get_tree(), "idle_frame")
	va.silence_engine()
	for p in [va._idle_p, va._low_p, va._mid_p, va._high_p]:
		if p != null:
			assert_almost_eq(p.unit_db, -60.0, 0.01)
	va.restore_engine()
	if va._idle_p != null:
		assert_almost_eq(va._idle_p.unit_db, -8.0, 0.01)
	va.queue_free()

func test_pitch_bias_scales_the_whole_engine() -> void:
	var va: Spatial = VehicleAudioScript.new()
	add_child(va)
	yield(get_tree(), "idle_frame")
	va.pitch_bias = 1.0
	va.update_audio(0.5, 0.5, false)
	var plain: float = va._low_p.pitch_scale if va._low_p != null else 0.0
	va.pitch_bias = 1.1
	va.update_audio(0.5, 0.5, false)
	var biased: float = va._low_p.pitch_scale if va._low_p != null else 0.0
	assert_almost_eq(biased, plain * 1.1, 0.001)
	va.queue_free()

func test_oneshot_pool_does_not_reuse_one_player() -> void:
	var va: Spatial = VehicleAudioScript.new()
	add_child(va)
	yield(get_tree(), "idle_frame")
	assert_eq(va._oneshots.size(), 3)
	va.play_oneshot("res://audio/sfx/pu_pickup.wav", 1.0)
	va.play_oneshot("res://audio/sfx/impact_heavy.wav", 1.0)
	assert_ne(va._oneshots[0].stream, va._oneshots[1].stream)
	va.queue_free()

func test_every_powerup_has_its_own_pickup_pitch() -> void:
	var script = load("res://combat/powerups/powerup_pickup.gd")
	assert_ne(script, null)
	var node = script.new()
	assert_true(node.has_method("_pickup_pitch"))
	var ids: Array = ["boost", "shield", "repair", "radial_shockwave", "homing_triple", "leader_strike", "rapid_bolts", "mine"]
	var seen: Dictionary = {}
	for id in ids:
		var pitch: float = node._pickup_pitch(id)
		assert_ne(stepify(pitch, 0.001), 1.0, "%s should not use the generic pitch" % id)
		seen[str(pitch)] = true
	assert_eq(seen.size(), ids.size(), "each power-up should sound different on pickup")
	node.free()
