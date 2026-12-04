extends Node
# Dev rig: the career board with a tuned car, to check the rank readout, the TUNE chip
# and the under-rank warning.
var _n: int = 0
func _ready() -> void:
	Game.selected_car_path = "res://cars_branded/aventador/aventador.tres"
	var upg: Dictionary = Save.data.get("upgrades", {})
	var cd = load(Game.selected_car_path)
	if cd != null:
		upg[str(cd.id)] = {"engine": 3, "turbo": 2, "gearbox": 2, "brakes": 3, "tires": 2, "suspension": 2}
		Save.data["upgrades"] = upg
	Save.data["credits"] = 184500
	var base: int = cd.rank
	var eff: int = Progression.get_effective_rank(cd)
	print("[rig] rank base=%d tuned=%d (+%d over %d stages)" % [base, eff, eff - base, 14])
	print("[rig] underdog for ch1 ev1 = %.2f" % Progression.underdog_multiplier("ch1_01"))
	add_child((load("res://ui/screens/CareerMap.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == 30:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/career.png")
		print("[rig] shot")
		get_tree().quit()
