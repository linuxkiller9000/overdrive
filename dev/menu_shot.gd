extends Node
# Dev rig: the real main menu, photographed for a paint check.
var _n: int = 0
func _ready() -> void:
	add_child((load("res://ui/screens/MainMenu.tscn") as PackedScene).instance())
func _process(_d: float) -> void:
	_n += 1
	if _n == 45:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/menu_shot.png")
		print("[rig] shot saved")
		get_tree().quit()
