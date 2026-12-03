extends Control
# Renders a split-screen layout without a race running: --players=2|3|4 --out=path
var _out: String = "/downloads/split.png"
var _players: int = 3
var _n: int = 0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--players="):
			_players = int(a.substr(10))
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#080B14")
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)
	var ss = load("res://race/SplitScreen.tscn").instance()
	ss.preview_mode = true
	ss.player_count = _players
	add_child(ss)
	print("[split_shot] players=", _players)

func _process(_d: float) -> void:
	_n += 1
	if _n == 8:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[split_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
