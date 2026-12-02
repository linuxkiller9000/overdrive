extends Node
# Renders the garage screen to a PNG. Dev harness, not shipped content.
#   godot res://tools/garage_shot.tscn -- --car=1 --frames=45 --out=/downloads/garage.png
var _n: int = 0
var _frames: int = 45
var _out: String = "/downloads/garage.png"
var _car: int = -1
var _id: String = ""
var _screen: Node = null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--car="):
			var v: String = a.substr(6)
			if v.is_valid_integer():
				_car = int(v)
			else:
				_id = v
	Engine.time_scale = 1.0
	var roster = load("res://core/car_roster.gd")
	var cars: Array = roster.all()
	var pick: int = 0
	if _id != "":
		for i in range(cars.size()):
			if cars[i] != null and cars[i].id == _id:
				pick = i
	elif _car >= 0:
		pick = clamp(_car, 0, max(0, cars.size() - 1))
	if cars.size() > 0:
		Game.selected_car_path = cars[pick].resource_path
		print("[garage_shot] car ", pick, " = ", cars[pick].id, " of ", cars.size())
	_screen = (load("res://ui/screens/Garage.tscn") as PackedScene).instance()
	add_child(_screen)

func _process(_d: float) -> void:
	_n += 1
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		var err: int = img.save_png(_out)
		print("[garage_shot] wrote ", _out, " err=", err)
		get_tree().quit()
