extends Node

signal settings_changed()

const PRESET_LOW: int = 0
const PRESET_MEDIUM: int = 1
const PRESET_HIGH: int = 2
const SETTINGS_PATH: String = "user://settings.json"

var quality_preset: int = PRESET_LOW
# 0 off, 1 low (one shadow split), 2 high (as the track ships). Never turns shadows on for a track that ships them off.
var shadow_quality: int = 2
var resolution: Vector2 = Vector2(1920, 1080)
var fullscreen: bool = false
var borderless: bool = false
var vsync: bool = true
var fps_cap: int = 60
var motion_blur: bool = true
var camera_shake: bool = true
var assist_mode: bool = false
var respawn_after_destroy: bool = true
var steering_deadzone: float = 0.15
var hud_scale: float = 1.0
var colorblind_mode: int = 0
var reduced_motion: bool = false
var subtitles_enabled: bool = true
var master_volume: float = 0.85
var music_volume: float = 0.70
var sfx_volume: float = 0.90
var engine_volume: float = 0.95
# Audio diagnostics line on the race HUD: off unless he turns it on in Settings.
var audio_debug: bool = false
# Touch driving: hold nothing and the car still accelerates, brake takes priority.
var touch_auto_throttle: bool = true
var input_overrides: Dictionary = {}

func _ready() -> void:
	load_settings()
	apply_settings()

func to_dict() -> Dictionary:
	return {
		"quality_preset": quality_preset,
		"shadow_quality": shadow_quality,
		"resolution_x": int(resolution.x),
		"resolution_y": int(resolution.y),
		"fullscreen": fullscreen,
		"borderless": borderless,
		"vsync": vsync,
		"fps_cap": fps_cap,
		"motion_blur": motion_blur,
		"camera_shake": camera_shake,
		"assist_mode": assist_mode,
		"respawn_after_destroy": respawn_after_destroy,
		"steering_deadzone": steering_deadzone,
		"hud_scale": hud_scale,
		"colorblind_mode": colorblind_mode,
		"reduced_motion": reduced_motion,
		"subtitles_enabled": subtitles_enabled,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"engine_volume": engine_volume,
		"audio_debug": audio_debug,
		"touch_auto_throttle": touch_auto_throttle,
		"input_overrides": input_overrides
	}

func from_dict(d: Dictionary) -> void:
	quality_preset = int(clamp(int(d.get("quality_preset", PRESET_LOW)), PRESET_LOW, PRESET_HIGH))
	shadow_quality = int(clamp(int(d.get("shadow_quality", 2)), 0, 2))
	resolution = Vector2(
		max(640, int(d.get("resolution_x", 1920))),
		max(360, int(d.get("resolution_y", 1080)))
	)
	fullscreen = bool(d.get("fullscreen", false))
	borderless = bool(d.get("borderless", false))
	vsync = bool(d.get("vsync", true))
	fps_cap = int(d.get("fps_cap", 60))
	motion_blur = bool(d.get("motion_blur", true))
	camera_shake = bool(d.get("camera_shake", true))
	assist_mode = bool(d.get("assist_mode", false))
	respawn_after_destroy = bool(d.get("respawn_after_destroy", true))
	steering_deadzone = clamp(float(d.get("steering_deadzone", 0.15)), 0.02, 0.45)
	hud_scale = clamp(float(d.get("hud_scale", 1.0)), 0.75, 1.35)
	colorblind_mode = int(clamp(int(d.get("colorblind_mode", 0)), 0, 3))
	reduced_motion = bool(d.get("reduced_motion", false))
	subtitles_enabled = bool(d.get("subtitles_enabled", true))
	master_volume = clamp(float(d.get("master_volume", 0.85)), 0.0, 1.0)
	music_volume = clamp(float(d.get("music_volume", 0.70)), 0.0, 1.0)
	sfx_volume = clamp(float(d.get("sfx_volume", 0.90)), 0.0, 1.0)
	engine_volume = clamp(float(d.get("engine_volume", 0.95)), 0.0, 1.0)
	audio_debug = bool(d.get("audio_debug", false))
	touch_auto_throttle = bool(d.get("touch_auto_throttle", true))
	var overrides = d.get("input_overrides", {})
	input_overrides = overrides if overrides is Dictionary else {}

func save_settings(path: String = SETTINGS_PATH) -> int:
	var f: File = File.new()
	var err: int = f.open(path, File.WRITE)
	if err != OK:
		return err
	f.store_string(JSON.print(to_dict(), "  "))
	f.close()
	return OK

func load_settings(path: String = SETTINGS_PATH) -> int:
	var f: File = File.new()
	if not f.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var err: int = f.open(path, File.READ)
	if err != OK:
		return err
	var parsed: JSONParseResult = JSON.parse(f.get_as_text())
	f.close()
	if parsed.error == OK and parsed.result is Dictionary:
		from_dict(parsed.result)
		return OK
	return ERR_PARSE_ERROR

func apply_settings() -> void:
	OS.window_fullscreen = fullscreen
	OS.window_borderless = borderless
	OS.vsync_enabled = vsync
	Engine.target_fps = 0 if fps_cap <= 0 else fps_cap
	if not fullscreen and OS.get_name() != "Server":
		OS.window_size = resolution
	InputMap.action_set_deadzone("steer_left", steering_deadzone)
	InputMap.action_set_deadzone("steer_right", steering_deadzone)
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("SFX", sfx_volume)
	_set_bus_linear("Engine", engine_volume)
	emit_signal("settings_changed")

func apply_shadow_quality(root: Node) -> void:
	if root == null:
		return
	for n in root.get_children():
		if n is DirectionalLight:
			var dl: DirectionalLight = n
			if shadow_quality == 0:
				dl.shadow_enabled = false
			elif shadow_quality == 1 and dl.shadow_enabled:
				dl.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
				dl.directional_shadow_max_distance = min(dl.directional_shadow_max_distance, 100.0)

func get_particle_budget() -> int:
	match quality_preset:
		PRESET_LOW:
			return 24
		PRESET_MEDIUM:
			return 64
		_:
			return 128

func is_planar_reflection_enabled() -> bool:
	return quality_preset == PRESET_HIGH

func _set_bus_linear(bus_name: String, linear_val: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear_val <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear2db(max(linear_val, 0.001)))
