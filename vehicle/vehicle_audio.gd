class_name VehicleAudio
extends Spatial
# Engine, tyre, wind and one-shot audio for one car.
# Phone speakers lose the low end of the engine loop, so every engine layer carries this
# much extra gain. Master runs a compressor and a limiter, so it does not clip.
const ENGINE_BOOST_DB: float = 3.0
#
# Engine bands, low to high, are four loops of the same real recording pitched apart:
#   idle <- loop_0 (43 Hz, no pitch_scale applied)
#   low  <- loop_1_0 (60 Hz)
#   mid  <- loop_3_0 (70 Hz)
#   high <- loop_5_0 (77 Hz)
# and pitch_scale (0.8 + rpm_norm * 0.9) then stretches low/mid/high up to 1.7x at the
# limiter. Source and licences: CREDITS.md.
#
# The car you are driving uses plain (2D) players: it sits at the listener, and a
# 3D player there gains nothing while it can go silent on a device whose 3D audio
# path misbehaves (this is what made the race silent on Android while the menus,
# which use a 2D autoload player, still had sound). Other cars keep 3D players so
# they pan and fade with distance.

var _idle_p
var _low_p
var _mid_p
var _high_p
var _screech_p
var _wind_p
var _oneshots: Array = []
var _oneshot_i: int = 0
var pitch_bias: float = 1.0
var player_owned: bool = false   # set by the car before it enters the tree
var _paused_state: bool = false
var _was_drifting: bool = false

func _ready() -> void:
	# The engine loop keeps playing through get_tree().paused = true unless someone
	# pauses the streams: audio is not tied to _process, so pausing the tree left the
	# car roaring over the pause menu. Watch the paused flag from here instead.
	pause_mode = Node.PAUSE_MODE_PROCESS
	set_process(true)
	_idle_p = _make_loop("res://audio/engines/engine_idle.wav", "Engine")
	_low_p = _make_loop("res://audio/engines/engine_low.wav", "Engine")
	_mid_p = _make_loop("res://audio/engines/engine_mid.wav", "Engine")
	_high_p = _make_loop("res://audio/engines/engine_high.wav", "Engine")
	_screech_p = _make_loop("res://audio/sfx/tire_screech.wav", "SFX")
	_wind_p = _make_loop("res://audio/sfx/wind_loop.wav", "SFX")
	# Three players round-robin so a pickup landing on the same frame as an impact
	# does not cut the impact short.
	for i in range(3):
		var p: Node = _new_player()
		p.bus = "SFX"
		add_child(p)
		_oneshots.append(p)

func _process(_delta: float) -> void:
	var want: bool = get_tree().paused
	if want == _paused_state:
		return
	_paused_state = want
	for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
		if p != null:
			p.stream_paused = want
	for p in _oneshots:
		if p != null:
			p.stream_paused = want

func _new_player() -> Node:
	if player_owned:
		return AudioStreamPlayer.new()
	var p3: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p3.unit_size = 12.0
	p3.max_distance = 120.0
	return p3

func _make_loop(path: String, bus_name: String) -> Node:
	var p: Node = _new_player()
	p.bus = bus_name
	_set_db(p, -12.0)
	add_child(p)
	if ResourceLoader.exists(path):
		var s: AudioStreamSample = load(path) as AudioStreamSample
		if s != null:
			s.loop_mode = AudioStreamSample.LOOP_FORWARD
			p.stream = s
			p.play()
	return p

func _set_db(p: Node, db: float) -> void:
	if p == null:
		return
	if p is AudioStreamPlayer3D:
		(p as AudioStreamPlayer3D).unit_db = db
	else:
		(p as AudioStreamPlayer).volume_db = db

func _get_db(p: Node) -> float:
	if p == null:
		return -80.0
	if p is AudioStreamPlayer3D:
		return (p as AudioStreamPlayer3D).unit_db
	return (p as AudioStreamPlayer).volume_db

func update_audio(rpm_norm: float, speed_norm: float, is_drifting: bool) -> void:
	# Watchdog: a loop that should be running but is not (the device suspended the
	# stream, a sample failed to load, a platform quirk) gets restarted here.
	if _idle_p != null and not _idle_p.playing:
		for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
			if p != null and p.stream != null and not p.playing:
				p.play()
	var pitch: float = (0.8 + rpm_norm * 0.9) * pitch_bias
	_set_db(_idle_p, linear2db(max(0.01, 1.0 - rpm_norm * 2.2)) - 8.0 + ENGINE_BOOST_DB)
	_set_db(_low_p, linear2db(max(0.01, 1.0 - abs(rpm_norm - 0.35) * 2.5)) - 6.0 + ENGINE_BOOST_DB)
	_set_db(_mid_p, linear2db(max(0.01, 1.0 - abs(rpm_norm - 0.65) * 2.5)) - 5.0 + ENGINE_BOOST_DB)
	_set_db(_high_p, linear2db(max(0.01, (rpm_norm - 0.55) * 2.2)) - 4.0 + ENGINE_BOOST_DB)
	_low_p.pitch_scale = pitch
	_mid_p.pitch_scale = pitch
	_high_p.pitch_scale = pitch
	# The screech loop keeps running silently (-45 dB) between drifts, so without this
	# it unmutes at whatever phase it happens to be in. Restart on the rising edge so the
	# squeal starts on the recorded attack, on the same frame the marks start laying.
	if is_drifting and not _was_drifting and _screech_p != null and _screech_p.stream != null:
		_screech_p.play(0.0)
	_was_drifting = is_drifting
	_set_db(_screech_p, -6.0 if is_drifting else -45.0)
	_set_db(_wind_p, lerp(-40.0, -8.0, clamp(speed_norm, 0.0, 1.0)))

func play_oneshot(path: String, pitch: float = 1.0) -> void:
	if not ResourceLoader.exists(path) or _oneshots.empty():
		return
	var p: Node = _oneshots[_oneshot_i]
	_oneshot_i = (_oneshot_i + 1) % _oneshots.size()
	p.stream = load(path)
	p.pitch_scale = pitch
	p.play()

# A wrecked or eliminated car should go quiet: _physics_process stops calling
# update_audio, so without this the engine keeps its last loudness forever.
func silence_engine() -> void:
	for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
		_set_db(p, -60.0)

func restore_engine() -> void:
	if _idle_p == null:
		return
	for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
		if p != null and not p.playing:
			p.play()
	_set_db(_idle_p, -8.0 + ENGINE_BOOST_DB)

# Used by the pause menu diagnostics line: is the race audio actually running?
func audio_state() -> String:
	if _idle_p == null:
		return "no players"
	return "%s idle %.0fdB%s" % [
		"2D" if player_owned else "3D",
		_get_db(_idle_p),
		"" if _idle_p.playing else " STOPPED",
	]
