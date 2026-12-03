class_name VehicleAudio
extends Spatial

var _idle_p: AudioStreamPlayer3D
var _low_p: AudioStreamPlayer3D
var _mid_p: AudioStreamPlayer3D
var _high_p: AudioStreamPlayer3D
var _screech_p: AudioStreamPlayer3D
var _wind_p: AudioStreamPlayer3D
var _oneshots: Array = []
var _oneshot_i: int = 0
var pitch_bias: float = 1.0

func _ready() -> void:
	_idle_p = _make_loop("res://audio/engines/engine_idle.wav", "Engine")
	_low_p = _make_loop("res://audio/engines/engine_low.wav", "Engine")
	_mid_p = _make_loop("res://audio/engines/engine_mid.wav", "Engine")
	_high_p = _make_loop("res://audio/engines/engine_high.wav", "Engine")
	_screech_p = _make_loop("res://audio/sfx/tire_screech.wav", "SFX")
	_wind_p = _make_loop("res://audio/sfx/wind_loop.wav", "SFX")
	# Three players round-robin so a pickup landing on the same frame as an impact
	# does not cut the impact short.
	for i in range(3):
		var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p.bus = "SFX"
		add_child(p)
		_oneshots.append(p)

func _make_loop(path: String, bus_name: String) -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p.bus = bus_name
	p.unit_db = -12.0
	if ResourceLoader.exists(path):
		var s: AudioStreamSample = load(path) as AudioStreamSample
		if s != null:
			s.loop_mode = AudioStreamSample.LOOP_FORWARD
			p.stream = s
			p.play()
	add_child(p)
	return p

func update_audio(rpm_norm: float, speed_norm: float, is_drifting: bool) -> void:
	var pitch: float = (0.8 + rpm_norm * 0.9) * pitch_bias
	_idle_p.unit_db = linear2db(max(0.01, 1.0 - rpm_norm * 2.2)) - 8.0
	_low_p.unit_db = linear2db(max(0.01, 1.0 - abs(rpm_norm - 0.35) * 2.5)) - 6.0
	_mid_p.unit_db = linear2db(max(0.01, 1.0 - abs(rpm_norm - 0.65) * 2.5)) - 5.0
	_high_p.unit_db = linear2db(max(0.01, (rpm_norm - 0.55) * 2.2)) - 4.0
	_low_p.pitch_scale = pitch
	_mid_p.pitch_scale = pitch
	_high_p.pitch_scale = pitch
	_screech_p.unit_db = -6.0 if is_drifting else -45.0
	_wind_p.unit_db = lerp(-40.0, -8.0, clamp(speed_norm, 0.0, 1.0))

func play_oneshot(path: String, pitch: float = 1.0) -> void:
	if not ResourceLoader.exists(path) or _oneshots.empty():
		return
	var p: AudioStreamPlayer3D = _oneshots[_oneshot_i]
	_oneshot_i = (_oneshot_i + 1) % _oneshots.size()
	p.stream = load(path)
	p.pitch_scale = pitch
	p.play()

# A wrecked or eliminated car should go quiet: _physics_process stops calling
# update_audio, so without this the engine keeps its last loudness forever.
func silence_engine() -> void:
	for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
		if p != null:
			p.unit_db = -60.0

func restore_engine() -> void:
	if _idle_p == null:
		return
	for p in [_idle_p, _low_p, _mid_p, _high_p, _screech_p, _wind_p]:
		if p != null and not p.playing:
			p.play()
	_idle_p.unit_db = -8.0
