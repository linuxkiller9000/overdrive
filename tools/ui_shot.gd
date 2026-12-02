extends Node
# godot ... res://tools/ui_shot.tscn -- --scene=res://x.tscn --out=/tmp/ui.png [--select=accelerate]
var _n: int = 0
var _out: String = "/tmp/ui.png"
var _sel: String = ""
var _inst: Node
func _ready() -> void:
	var sc: String = ""
	for a in OS.get_cmdline_args():
		if a.begins_with("--scene="): sc = a.substr(8)
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--select="): _sel = a.substr(9)
	_inst = (load(sc) as PackedScene).instance()
	add_child(_inst)
func _process(_d: float) -> void:
	_n += 1
	if _n == 3 and _sel != "" and _inst.has_method("_select"):
		_inst._select(_sel)
	if _n == 8:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out)
		get_tree().quit()
