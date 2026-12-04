extends Node
# Dev rig: a real race with the audio debug line on, so the line is checked on the HUD it
# will actually sit on.
var _n: int = 0
func _ready() -> void:
	Settings.audio_debug = true
	Game.quick_laps = 2
	add_child((load("res://race/Race.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == 240:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/hud_audio.png")
		print("[rig] hud shot")
		get_tree().quit()
