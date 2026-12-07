extends Node
# Dev rig: the tuning screen as a player sees it, with some stages already bought.
var _n: int = 0
func _ready() -> void:
	Game.selected_car_path = "res://cars_branded/aventador/aventador.tres"
	var upg: Dictionary = Save.data.get("upgrades", {})
	var cd = load(Game.selected_car_path)
	if cd != null:
		upg[str(cd.id)] = {"engine": 2, "turbo": 1, "brakes": 3, "tires": 1}
		Save.data["upgrades"] = upg
		Save.data["credits"] = 26500
	add_child((load("res://ui/screens/Upgrades.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == 30:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/tuning.png")
		print("[rig] shot")
		get_tree().quit()
