extends Node
var _n: int = 0
var _hud: Node
var _car: Node
func _ready() -> void:
	_hud = (load("res://ui/hud/RaceHUD.tscn") as PackedScene).instance()
	add_child(_hud)
	_car = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	_car.is_player = true
	add_child(_car)
	_car.pickup_powerup("homing_triple"); _car.pickup_powerup("shield")
	_car.inventory.cycle_slot(); _car.inventory.health = 72.0
func _process(_d: float) -> void:
	_n += 1
	_hud.update_hud(_car, 3, 8, 3, 61.2, false)
	if _n == 8:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y(); img.save_png("/tmp/hud.png"); get_tree().quit()
