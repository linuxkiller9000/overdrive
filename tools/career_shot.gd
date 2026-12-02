extends Node
# Renders the career board to a PNG. Dev harness, not shipped content.
#   godot res://tools/career_shot.tscn -- --chapter=2 --event=3 --seed=1 --frames=20 --out=/downloads/career.png
var _n: int = 0
var _frames: int = 20
var _out: String = "/downloads/career.png"
var _chapter: int = 1
var _event: int = 1
var _seed: int = 0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--chapter="): _chapter = int(a.substr(10))
		if a.begins_with("--event="): _event = int(a.substr(8))
		if a.begins_with("--seed="): _seed = int(a.substr(7))
	if _seed == 1:
		Save.data["career_stars"] = {"ch1_01": 3, "ch1_02": 3, "ch1_03": 2, "ch1_04": 1}
		Save.data["credits"] = 28450
	Save.data["career_last_event"] = "ch%d_%02d" % [_chapter, _event]
	add_child((load("res://ui/screens/CareerMap.tscn") as PackedScene).instance())
	print("[career_shot] chapter ", _chapter, " event ", _event, " stars ", Progression.get_total_career_stars())

func _process(_d: float) -> void:
	_n += 1
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		var err: int = img.save_png(_out)
		print("[career_shot] wrote ", _out, " err=", err)
		get_tree().quit()
