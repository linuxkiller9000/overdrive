extends Node
var _n: int = 0
var _g: Control = null

func _ready() -> void:
	Game.selected_car_path = "res://cars_branded/aventador/aventador.tres"
	var cd = load(Game.selected_car_path)
	if cd != null:
		Progression.save_car_customization(str(cd.id), {
			"paint_hex": "#D42A1E", "paint_type": 2, "rim_style": 0, "decal_style": 0,
			"underglow_hex": "#1E5AC8", "nitro_hex": "#E8761A", "kit": 2})
	_g = (load("res://ui/screens/Garage.tscn") as PackedScene).instance()
	add_child(_g)

func _process(_d: float) -> void:
	_n += 1
	if _n == 25:
		_g.call("_customize")
	elif _n == 45:
		_shot("/tmp/custom_panel.png")
		for c in _g.get_children():
			if c.has_signal("closed"):
				c.call("_on_close")
				break
	elif _n == 70:
		_shot("/tmp/custom_car.png")
		get_tree().quit()

func _shot(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
	print("[rig] shot %s" % path)
