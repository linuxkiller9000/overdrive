extends Node
# Renders a race start so a duel grid can be looked at. Dev harness.
#   godot res://tools/duel_shot.tscn -- --event=ch2_06 --frames=20 --out=/downloads/duel.png
var _n: int = 0
var _frames: int = 20
var _out: String = "/downloads/duel.png"

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--event="): Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
	Engine.time_scale = 1.0
	add_child((load("res://race/Race.tscn") as PackedScene).instance())
	print("[duel_shot] event ", Game.selected_event_path)

func _process(_d: float) -> void:
	_n += 1
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[duel_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
