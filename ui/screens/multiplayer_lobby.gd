extends Control

onready var ip_input: LineEdit = $Margin/VBox/ControlsRow/IpInput
onready var status_lbl: Label = $Margin/VBox/StatusLabel
onready var peer_list: Label = $Margin/VBox/PeerList
onready var host_btn: Button = $Margin/VBox/ControlsRow/HostButton

func _ready() -> void:
	Net.connect("peer_list_updated", self, "_on_peers_updated")
	Net.connect("connection_status_changed", self, "_on_status_changed")
	host_btn.grab_focus()

func _on_HostButton_pressed() -> void:
	Audio.play_ui_click()
	Net.host_server(Net.DEFAULT_PORT, 2450)

func _on_JoinButton_pressed() -> void:
	Audio.play_ui_click()
	Net.join_server(ip_input.text.strip_edges(), Net.DEFAULT_PORT)

func _on_StartButton_pressed() -> void:
	if get_tree().network_peer != null and get_tree().is_network_server():
		Net.start_match()   # everyone loads the race, host included

func _on_BackButton_pressed() -> void:
	Net.disconnect_net()
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _on_peers_updated(p: Dictionary) -> void:
	var lines: Array = []
	for id in p.keys():
		var info: Dictionary = p[id]
		lines.append("Peer %d | %s | Car: %s | Rank: %d" % [int(id), str(info["name"]), str(info["car_id"]), int(info["rank"])])
	peer_list.text = "CONNECTED RACERS:\n" + ("\n".join(lines) if not lines.empty() else "(None)")

func _on_status_changed(msg: String) -> void:
	status_lbl.text = "STATUS: " + msg
