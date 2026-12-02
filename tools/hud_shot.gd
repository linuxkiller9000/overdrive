extends Node
var _n: int = 0
var _hud: Node
var _car: Node
var _hp: float = 100.0
var _car_path: String = ""
var _nit: float = 35.0
var _ns: int = 0
var _bt: float = 0.0
var _out: String = "/tmp/hud.png"
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--hp="): _hp = float(a.substr(5))
		if a.begins_with("--nitro="): _nit = float(a.substr(8))
		if a.begins_with("--nstate="): _ns = int(a.substr(9))
		if a.begins_with("--btime="): _bt = float(a.substr(8))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--car="): _car_path = a.substr(6)
	_hud = (load("res://ui/hud/RaceHUD.tscn") as PackedScene).instance()
	add_child(_hud)
	_car = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	_car.is_player = true
	if _car_path != "":
		_car.car_data = load(_car_path)
	add_child(_car)
	_car.pickup_powerup("homing_triple"); _car.pickup_powerup("shield")
	_car.nitro.amount = _nit; _car.nitro.state = _ns; _car.nitro.burn_time = _bt
	_car.inventory.cycle_slot(); _car.inventory.health = _hp / 100.0 * _car.inventory.max_health
func _process(_d: float) -> void:
	_n += 1
	_car.nitro.amount = _nit; _car.nitro.state = _ns; _car.nitro.burn_time = _bt; _car.set_physics_process(false)
	_hud.update_hud(_car, 3, 8, 3, 61.2, false)
	if _n == 8:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y(); img.save_png(_out); get_tree().quit()
