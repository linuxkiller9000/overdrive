extends Node
# Dev test: Settings.shadow_quality persists through save/load, and race_manager applies it on a
# fresh race (restart = new Race instance). Also shoots the settings screen.
var _n: int = 0
var _scr: Node = null
func _ready() -> void:
	Settings.shadow_quality = 2
	Settings.save_settings()
	Settings.shadow_quality = 2
	Settings.load_settings()
	print("[ShadowTest] after reload shadow_quality=", Settings.shadow_quality, " (want 1)")
	_scr = (load("res://ui/screens/SettingsScreen.tscn") as PackedScene).instance()
	call_deferred("_rects")
	add_child(_scr)
func _process(_dt: float) -> void:
	_n += 1
	if _n == 19:
		_rects()
	if _n == 20:
		var im = get_viewport().get_texture().get_data(); im.flip_y(); im.save_png("/downloads/settings_shadows.png")
		_scr.queue_free()
		Game.selected_track_path = "res://data/tracks/dijon.tres"
		for k in range(2):
			var r: Node = (load("res://race/Race.tscn") as PackedScene).instance()
			add_child(r)
			for w in range(8):
				yield(get_tree(), "idle_frame")
			var dl = r.track.get_node_or_null("DirectionalLight")
			print("[ShadowTest] race ", k, " ", r.track.filename, " shadow_enabled=", dl.shadow_enabled, " mode=", dl.directional_shadow_mode, " (0 = ORTHOGONAL, 1 = 2 splits) dist=", dl.directional_shadow_max_distance)
			r.queue_free()
		Settings.shadow_quality = 2
		Settings.save_settings()
		get_tree().quit()
func _rects() -> void:
	print("[ShadowTest] apply rect ", _scr.apply_btn.get_global_rect(), " viewport ", get_viewport().size, " root ", get_viewport().get_visible_rect())
