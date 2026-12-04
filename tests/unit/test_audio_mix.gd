extends "res://addons/gut/test.gd"
# Race audio behaviour that can be checked without a sound device.

const VehicleAudioScript = preload("res://vehicle/vehicle_audio.gd")

func _make_va(player_owned: bool):
	var va = VehicleAudioScript.new()
	va.player_owned = player_owned
	add_child(va)
	return va

func test_own_car_uses_2d_players_and_other_cars_use_3d() -> void:
	var mine = _make_va(true)
	var other = _make_va(false)
	assert_eq(mine._idle_p is AudioStreamPlayer, true, "the car you drive must not depend on the 3D audio path")
	assert_eq(other._idle_p is AudioStreamPlayer3D, true, "other cars stay positional")
	mine.free()
	other.free()

func test_engine_loops_actually_start() -> void:
	var va = _make_va(true)
	assert_eq(va._idle_p.playing, true, "engine idle loop should be running")
	assert_eq(va._wind_p.playing, true, "wind loop should be running")
	va.free()

func test_engine_goes_quiet_on_wreck_and_comes_back() -> void:
	var va = _make_va(true)
	va.silence_engine()
	assert_almost_eq(va._get_db(va._idle_p), -60.0, 0.01)
	va.restore_engine()
	# restore_engine puts the idle loop back at its normal level, which carries the
	# phone-speaker boost applied to every engine layer.
	assert_almost_eq(va._get_db(va._idle_p), -8.0 + va.ENGINE_BOOST_DB, 0.01)
	va.free()

func test_pitch_bias_scales_the_whole_engine() -> void:
	var va = _make_va(true)
	va.pitch_bias = 1.0
	va.update_audio(0.5, 0.5, false)
	var plain: float = va._low_p.pitch_scale
	va.pitch_bias = 1.1
	va.update_audio(0.5, 0.5, false)
	assert_almost_eq(va._low_p.pitch_scale, plain * 1.1, 0.001)
	va.free()

func test_oneshot_pool_does_not_reuse_one_player() -> void:
	var va = _make_va(true)
	assert_eq(va._oneshots.size(), 3)
	va.play_oneshot("res://audio/sfx/pu_pickup.wav", 1.0)
	va.play_oneshot("res://audio/sfx/impact_heavy.wav", 1.0)
	assert_ne(va._oneshots[0].stream, va._oneshots[1].stream)
	va.free()

func test_every_powerup_has_its_own_pickup_pitch() -> void:
	var script = load("res://combat/powerups/powerup_pickup.gd")
	assert_ne(script, null)
	var node = script.new()
	var ids: Array = ["boost", "shield", "repair", "radial_shockwave", "homing_triple", "leader_strike", "rapid_bolts", "mine"]
	var seen: Dictionary = {}
	for id in ids:
		var pitch: float = node._pickup_pitch(id)
		assert_ne(stepify(pitch, 0.001), 1.0, "%s should not use the generic pitch" % id)
		seen[str(pitch)] = true
	assert_eq(seen.size(), ids.size(), "each power-up should sound different on pickup")
	node.free()
