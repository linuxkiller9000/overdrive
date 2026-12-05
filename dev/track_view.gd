extends Node
# Dev rig: the player's actual chase view of one track, for judging how the world looks.
# Usage: godot --path . dev/track_view.tscn -- --track=res://data/tracks/coastal_sunset_a.tres --out=/tmp/v_coastal
var _n: int = 0
var _track: String = "res://data/tracks/coastal_sunset_a.tres"
var _out: String = "/tmp/track_view"
var _frame: int = 240
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		if a.begins_with("--out="):
			_out = a.substr(6)
	var td = load(_track)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	print("[view] track=%s scene=%s" % [_track, str(td.track_scene_path) if td != null else "?"])
	add_child((load("res://race/Race.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == _frame:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + ".png")
		print("[view] saved " + _out + ".png")
		get_tree().quit()
