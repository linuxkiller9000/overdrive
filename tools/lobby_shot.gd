extends Node
# Lobby render check: instantiates the real MultiplayerLobby screen and captures it.
var _n: int = 0
func _ready() -> void:
	var l: Control = (load("res://ui/screens/MultiplayerLobby.tscn") as PackedScene).instance()
	add_child(l)
	# Dev hook: seed a believable lobby so the roster panel is photographed populated.
	var net: Node = get_node_or_null("/root/Net")
	if net != null:
		net.host_server()
		net.peers[2] = {"name": "RASHID", "car_id": "doutrive_78", "rank": 2310, "ready": true}
		net.peers[3] = {"name": "M. ADEL", "car_id": "maybach_s", "rank": 2680, "ready": true}
		net.emit_signal("peer_list_updated", net.peers)
func _process(_d: float) -> void:
	_n += 1
	if _n == 25:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/lobby.png")
		get_tree().quit()
