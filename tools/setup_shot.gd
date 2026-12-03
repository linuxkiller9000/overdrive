extends Node
# Renders the race setup screen so the lobby layout can be looked at. Dev harness.
#   godot res://tools/setup_shot.tscn -- --players=2 --frames=12 --out=/downloads/setup2.png
var _n: int = 0
var _frames: int = 12
var _out: String = "/downloads/setup.png"
var _players: int = 2

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--players="): _players = int(a.substr(10))
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
	var scn: PackedScene = load("res://ui/screens/PlayerSetup.tscn")
	var s = scn.instance()
	add_child(s)
	s.players = _players
	s._rebuild()

func _process(_d: float) -> void:
	_n += 1
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[setup_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
