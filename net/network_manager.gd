extends Node

signal peer_list_updated(peers)
signal connection_status_changed(status_text)

const DEFAULT_PORT: int = 28960
const MAX_PLAYERS: int = 8

var peers: Dictionary = {} # peer_id -> {"name": String, "car_id": String, "rank": int, "ready": bool}
var is_dedicated_server: bool = false
var host_rank: int = 2450

func _ready() -> void:
	get_tree().connect("network_peer_connected", self, "_on_peer_connected")
	get_tree().connect("network_peer_disconnected", self, "_on_peer_disconnected")
	get_tree().connect("connected_to_server", self, "_on_connected_ok")
	get_tree().connect("connection_failed", self, "_on_connected_fail")
	get_tree().connect("server_disconnected", self, "_on_server_disconnected")

	for arg in OS.get_cmdline_args():
		if arg == "--dedicated-server":
			is_dedicated_server = true
			host_server(DEFAULT_PORT)
			print("[Net] Dedicated ENet server started on port %d." % DEFAULT_PORT)

func host_server(port: int = DEFAULT_PORT, rank: int = 2450) -> int:
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	var err: int = peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		emit_signal("connection_status_changed", "Failed to host (err %d)" % err)
		return err
	get_tree().network_peer = peer
	host_rank = rank
	peers.clear()
	if not is_dedicated_server:
		peers[1] = {"name": "HOST", "car_id": str(Save.data.get("selected_car", "vortex_rs")), "rank": rank, "ready": true}
	emit_signal("peer_list_updated", peers)
	emit_signal("connection_status_changed", "Hosting ENet server on port %d" % port)
	return OK

func join_server(ip: String, port: int = DEFAULT_PORT) -> int:
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	var err: int = peer.create_client(ip, port)
	if err != OK:
		emit_signal("connection_status_changed", "Failed to connect (err %d)" % err)
		return err
	get_tree().network_peer = peer
	emit_signal("connection_status_changed", "Connecting to %s:%d..." % [ip, port])
	return OK

func disconnect_net() -> void:
	if get_tree().network_peer != null:
		get_tree().network_peer.close_connection()
		get_tree().network_peer = null
	peers.clear()
	emit_signal("peer_list_updated", peers)
	emit_signal("connection_status_changed", "Disconnected")

func _on_peer_connected(id: int) -> void:
	if get_tree().is_network_server():
		rpc_id(id, "_client_receive_peers", peers)

func _on_peer_disconnected(id: int) -> void:
	peers.erase(id)
	emit_signal("peer_list_updated", peers)

func _on_connected_ok() -> void:
	var my_car: String = str(Save.data.get("selected_car", "vortex_rs"))
	rpc_id(1, "_server_register_peer", "Player_%d" % get_tree().get_network_unique_id(), my_car, host_rank)
	emit_signal("connection_status_changed", "Connected to server")

func _on_connected_fail() -> void:
	emit_signal("connection_status_changed", "Connection failed")

func _on_server_disconnected() -> void:
	peers.clear()
	emit_signal("peer_list_updated", peers)
	emit_signal("connection_status_changed", "Server disconnected")

master func _server_register_peer(player_name: String, car_id: String, rank: int) -> void:
	var sender_id: int = get_tree().get_rpc_sender_id()
	if not Matchmaker.is_rank_compatible(host_rank, rank):
		rpc_id(sender_id, "_client_rejected", "Rank out of lobby bracket (+/- %d)" % Matchmaker.RANK_TOLERANCE)
		return
	peers[sender_id] = {"name": player_name, "car_id": car_id, "rank": rank, "ready": false}
	rpc("_client_receive_peers", peers)
	emit_signal("peer_list_updated", peers)

puppet func _client_receive_peers(updated_peers: Dictionary) -> void:
	peers = updated_peers
	emit_signal("peer_list_updated", peers)

puppet func _client_rejected(reason: String) -> void:
	emit_signal("connection_status_changed", "Rejected: " + reason)
	disconnect_net()
