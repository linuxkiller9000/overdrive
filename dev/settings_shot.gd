extends Node
var _n: int = 0
func _ready() -> void:
	Settings.audio_debug = true
	add_child((load("res://ui/screens/SettingsScreen.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == 25:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/settings_audio.png")
		print("[rig] settings shot")
		get_tree().quit()
