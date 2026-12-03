extends Node
# Lobby render check: instantiates the real MultiplayerLobby screen and captures it.
var _n: int = 0
func _ready() -> void:
	var l: Control = (load("res://ui/screens/MultiplayerLobby.tscn") as PackedScene).instance()
	add_child(l)
func _process(_d: float) -> void:
	_n += 1
	if _n == 25:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/lobby.png")
		get_tree().quit()
