extends Node

var _music_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _current_music_path: String = ""
var _duck_timer: float = 0.0

func _ready() -> void:
	_ensure_buses_and_master_mix()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "SFX"
	add_child(_ui_player)

	Events.connect("takedown", self, "_on_takedown_duck")
	Events.connect("lap_completed", self, "_on_lap_completed")

func _ensure_buses_and_master_mix() -> void:
	for bus_name in ["Music", "SFX", "Engine"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	# Add Master compressor + limiter for consistent loudness without clipping
	if AudioServer.get_bus_effect_count(0) == 0:
		var comp: AudioEffectCompressor = AudioEffectCompressor.new()
		comp.threshold = -10.0
		comp.ratio = 3.0
		AudioServer.add_bus_effect(0, comp)
		var lim: AudioEffectLimiter = AudioEffectLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)

func _process(delta: float) -> void:
	if _duck_timer > 0.0:
		_duck_timer = max(0.0, _duck_timer - delta)
		if _duck_timer <= 0.0:
			_music_player.volume_db = 0.0

func duck_music(duration_s: float = 0.7, duck_db: float = -5.5) -> void:
	_music_player.volume_db = duck_db
	_duck_timer = duration_s

func _on_takedown_duck(_a, _v) -> void:
	duck_music(0.8, -6.0)

func _on_lap_completed(car, lap: int) -> void:
	if car != null and car.get("is_player") == true and lap >= 3:
		play_music("res://audio/music/race_final_lap.wav")

func play_music(path: String) -> void:
	if _current_music_path == path and _music_player.playing:
		return
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_current_music_path = path
	_music_player.stream = stream
	_music_player.play()

func stop_music() -> void:
	_music_player.stop()
	_current_music_path = ""

func play_sfx(path: String, pitch_scale: float = 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_ui_player.stream = stream
	_ui_player.pitch_scale = pitch_scale
	_ui_player.play()

func play_ui_focus() -> void:
	play_sfx("res://audio/ui/ui_focus.wav", 1.0)

func play_ui_click() -> void:
	play_sfx("res://audio/ui/ui_click.wav", 1.0)

func play_ui_back() -> void:
	play_sfx("res://audio/ui/ui_back.wav", 1.0)
