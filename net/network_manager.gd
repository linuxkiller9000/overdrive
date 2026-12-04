extends Node

signal peer_list_updated(peers)
signal connection_status_changed(status_text)

const DEFAULT_PORT: int = 28960
const MAX_PLAYERS: int = 8

var peers: Dictionary = {} # peer_id -> {"name": String, "car_id": String, "rank": int, "ready": bool}
var is_dedicated_server: bool = false
var host_rank: int = 2450
var _autostart: bool = false
var _match_started: bool = false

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
		elif arg == "--mp-host":
			# Dev/test hook: host a lobby straight from boot.
			Settings.assist_mode = true
			call_deferred("host_server", DEFAULT_PORT)
		elif arg.begins_with("--mp-join="):
			Settings.assist_mode = true
			call_deferred("join_server", arg.substr(10), DEFAULT_PORT)
		elif arg == "--mp-autostart":
			# Dev/test hook: host starts the match as soon as one client is in.
			_autostart = true

func host_server(port: int = DEFAULT_PORT, rank: int = -1) -> int:
	if rank < 0:
		rank = local_rank()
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

# The rank a player brings to the lobby is the one the garage shows for the car they
# picked. A client used to send host_rank, which on a client is just the default, so
# every bracket check compared 2450 with 2450 and passed.
func local_rank() -> int:
	var car = load(Game.selected_car_path)
	if car == null:
		return 2450
	return Progression.get_effective_rank(car)

func _on_peer_disconnected(id: int) -> void:
	peers.erase(id)
	emit_signal("peer_list_updated", peers)
	# everyone still in the lobby needs the new list, not just the host
	if get_tree().is_network_server():
		rpc("_client_receive_peers", peers)

func _on_connected_ok() -> void:
	var my_car: String = str(Save.data.get("selected_car", "vortex_rs"))
	rpc_id(1, "_server_register_peer", "Player_%d" % get_tree().get_network_unique_id(), my_car, local_rank())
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
	_log("peer %d registered (%d in lobby)" % [sender_id, peers.size()])
	if _autostart and not _match_started and get_tree().is_network_server() and peers.size() >= 2:
		start_match()

# Host entry point (lobby START button and --mp-autostart): everyone loads the race.
func start_match() -> void:
	if not get_tree().is_network_server():
		return
	_match_started = true
	if _autostart:
		# Dev/test hook: short race, light grid, so llvmpipe test runs stay fast.
		Game.quick_laps = 1
		Game.quick_ai = 1
	_log("start_match: track %s" % Game.selected_track_path)
	rpc("start_race", Game.selected_track_path, Game.quick_laps)
	_go_race(Game.selected_track_path, Game.quick_laps)

puppet func start_race(track_path: String, laps: int = 3) -> void:
	if get_tree().is_network_server():
		return   # the host starts itself in start_match
	_log("start_race received: %s laps %d" % [track_path, laps])
	_go_race(track_path, laps)

# Lobby pick (host's track + laps) shown read-only on peers.
puppet func _sync_lobby_pick(track_path: String, laps: int) -> void:
	Game.selected_track_path = track_path
	Game.quick_laps = laps
	emit_signal("lobby_pick_updated", track_path, laps)

func _go_race(track_path: String, laps: int = 3) -> void:
	Game.selected_track_path = track_path
	if laps > 0:
		Game.quick_laps = laps
	Game.selected_event_path = "res://data/events/neon_district_quick.tres"
	# A peer can receive start_race while its own menu transition is still in
	# flight; two SceneLoader changes in the same window collide and the menu
	# wins, stranding the client outside the race. Let the current change settle,
	# then verify the race actually arrived and retry once if it did not.
	_change_race_after_settle()

func _change_race_after_settle() -> void:
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	SceneLoader.change_scene("res://race/Race.tscn", true)
	yield(get_tree().create_timer(2.5), "timeout")
	var cur: Node = get_tree().current_scene
	if cur == null or str(cur.filename).find("Race.tscn") == -1:
		_log("race change lost the scene race, retrying")
		SceneLoader.change_scene("res://race/Race.tscn", false)

func _log(msg: String) -> void:
	print("[Net] ", msg)
	var path: String = "/tmp/mp_host.txt" if get_tree().is_network_server() or get_tree().network_peer == null else "/tmp/mp_client.txt"
	_append_log(path, "%d %s" % [OS.get_ticks_msec(), msg])

static func _append_log(path: String, line: String) -> void:
	var f: File = File.new()
	if not f.file_exists(path):
		if f.open(path, File.WRITE) == OK:
			f.close()
	if f.open(path, File.READ_WRITE) == OK:
		f.seek_end()
		f.store_string(line + "\n")
		f.close()


puppet func _client_receive_peers(updated_peers: Dictionary) -> void:
	peers = updated_peers
	emit_signal("peer_list_updated", peers)

puppet func _client_rejected(reason: String) -> void:
	emit_signal("connection_status_changed", "Rejected: " + reason)
	disconnect_net()
