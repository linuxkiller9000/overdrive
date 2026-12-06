extends Control

const S = preload("res://ui/components/ui_style.gd")

onready var ip_input: LineEdit = $Margin/VBox/ControlsRow/IpInput
onready var status_lbl: Label = $Margin/VBox/StatusLabel
onready var roster_rows: VBoxContainer = $Margin/VBox/RosterCard/Pad/VBox/Rows
onready var roster_count: Label = $Margin/VBox/RosterCard/Pad/VBox/Header/Count
onready var host_btn: Button = $Margin/VBox/ControlsRow/HostButton
onready var track_lbl: Label = $Margin/VBox/PickRow/TrackLabel
onready var laps_lbl: Label = $Margin/VBox/LapsRow/LapsLabel
onready var det_env: Label = $Margin/VBox/DetailCard/Pad/Lines/DetailEnv
onready var det_track: Label = $Margin/VBox/DetailCard/Pad/Lines/DetailTrack
onready var det_info: Label = $Margin/VBox/DetailCard/Pad/Lines/DetailInfo
onready var map_preview: Control = $Margin/VBox/DetailCard/Pad/Lines/MapPreview
onready var track_prev: Button = $Margin/VBox/PickRow/PrevTrack
onready var track_next: Button = $Margin/VBox/PickRow/NextTrack
onready var laps_prev: Button = $Margin/VBox/LapsRow/PrevLaps
onready var laps_next: Button = $Margin/VBox/LapsRow/NextLaps

var _tracks: Array = []     # [{path, name, env, km}]
var _track_i: int = 0
var _laps: int = 3
var _peer_count: int = 0

func _ready() -> void:
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")
	Net.connect("peer_list_updated", self, "_on_peers_updated")
	Net.connect("connection_status_changed", self, "_on_status_changed")
	Net.connect("lobby_pick_updated", self, "_on_pick_updated")
	# Same asphalt backdrop the other hub screens use, instead of flat black.
	var flat_bg: Control = get_node_or_null("Bg")
	if flat_bg != null:
		flat_bg.visible = false
	var bg: Control = preload("res://ui/components/od_bg.gd").new()
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)
	move_child(bg, 0)
	_load_tracks()
	_laps = max(1, Game.quick_laps)
	_refresh()
	host_btn.grab_focus()

func _load_tracks() -> void:
	var dir: Directory = Directory.new()
	if dir.open("res://data/tracks") != OK:
		return
	dir.list_dir_begin(true, true)
	var fn: String = dir.get_next()
	while fn != "":
		if not dir.current_is_dir() and fn.ends_with(".tres"):
			var td = load("res://data/tracks/" + fn)
			if td != null:
				_tracks.append({
					"path": "res://data/tracks/" + fn,
					"name": str(td.get("display_name")),
					"env": str(td.get("environment_name")),
					"km": float(td.get("length_meters")) / 1000.0,
				})
		fn = dir.get_next()
	_tracks.sort_custom(self, "_by_env_then_name")
	for i in range(_tracks.size()):
		if str(_tracks[i]["path"]) == Game.selected_track_path:
			_track_i = i
			break

func _by_env_then_name(a: Dictionary, b: Dictionary) -> bool:
	if str(a["env"]) == str(b["env"]):
		return str(a["name"]) < str(b["name"])
	return str(a["env"]) < str(b["env"])

func _is_host() -> bool:
	return get_tree().network_peer != null and get_tree().is_network_server()

func _refresh() -> void:
	if _tracks.empty():
		track_lbl.text = "NO TRACKS FOUND"
		return
	var t: Dictionary = _tracks[int(clamp(_track_i, 0, _tracks.size() - 1))]
	track_lbl.text = "%s  //  %s  //  %.2f km" % [str(t["env"]).to_upper(), str(t["name"]), float(t["km"])]
	laps_lbl.text = str(_laps)
	det_env.text = str(t["env"]).to_upper()
	det_track.text = str(t["name"])
	det_info.text = "%.2f KM  //  %d LAPS  //  DRIVERS: YOU + %d" % [float(t["km"]), _laps, _peer_count]
	if map_preview != null and map_preview.has_method("load_track"):
		map_preview.load_track(str(t["path"]).get_file().get_basename())
	var editable: bool = _is_host()
	for b in [track_prev, track_next, laps_prev, laps_next]:
		b.disabled = not editable

func _push_pick() -> void:
	if _tracks.empty():
		return
	Game.selected_track_path = str(_tracks[_track_i]["path"])
	Game.quick_laps = _laps
	if _is_host():
		rpc("_sync_lobby_pick", Game.selected_track_path, _laps)
	_refresh()

func _on_prev_track_pressed() -> void:
	Audio.play_ui_click()
	if _tracks.empty():
		return
	_track_i = (_track_i - 1 + _tracks.size()) % _tracks.size()
	_push_pick()

func _on_next_track_pressed() -> void:
	Audio.play_ui_click()
	if _tracks.empty():
		return
	_track_i = (_track_i + 1) % _tracks.size()
	_push_pick()

func _on_prev_laps_pressed() -> void:
	Audio.play_ui_click()
	_laps = max(1, _laps - 1)
	_push_pick()

func _on_next_laps_pressed() -> void:
	Audio.play_ui_click()
	_laps = min(9, _laps + 1)
	_push_pick()

func _on_pick_updated(track_path: String, laps: int) -> void:
	for i in range(_tracks.size()):
		if str(_tracks[i]["path"]) == track_path:
			_track_i = i
			break
	_laps = max(1, laps)
	_refresh()

func _on_HostButton_pressed() -> void:
	Audio.play_ui_click()
	Net.host_server(Net.DEFAULT_PORT, 2450)

func _on_JoinButton_pressed() -> void:
	Audio.play_ui_click()
	Net.join_server(ip_input.text.strip_edges(), Net.DEFAULT_PORT)

func _on_StartButton_pressed() -> void:
	if get_tree().network_peer != null and get_tree().is_network_server():
		if not _tracks.empty():
			Game.selected_track_path = str(_tracks[_track_i]["path"])
			Game.quick_laps = _laps
		Net.start_match()   # everyone loads the race, host included

func _on_BackButton_pressed() -> void:
	Net.disconnect_net()
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _on_peers_updated(p: Dictionary) -> void:
	_peer_count = p.size()
	_refresh()
	_rebuild_roster(p)

func _rebuild_roster(p: Dictionary) -> void:
	if roster_rows == null:
		return
	for c in roster_rows.get_children():
		roster_rows.remove_child(c)
		c.queue_free()
	var ids: Array = p.keys()
	ids.sort()
	roster_count.text = "%d / %d" % [max(1, ids.size()), Net.MAX_PLAYERS]
	for id in ids:
		var info: Dictionary = p[id]
		var is_me: bool = int(id) == get_tree().get_network_unique_id()
		var is_host: bool = int(id) == 1
		var badge: String = "HOST" if is_host else "LAN"
		var badge_col: Color = S.GREEN if is_host else S.CYAN
		var who: String = "YOU" if is_me else str(info["name"]).to_upper()
		var car: String = str(info["car_id"]).replace("_", " ").to_upper()
		_add_roster_row(badge, badge_col, who, "%s   //   RANK %d" % [car, int(info["rank"])], S.TEXT if is_me else S.MUTED)
	# Empty slots keep the panel honest: a lobby that holds 8 shows 8.
	for i in range(ids.size(), Net.MAX_PLAYERS):
		_add_roster_row("--", S.MUTED, "OPEN SLOT", "waiting for a racer", S.MUTED)

func _add_roster_row(badge: String, badge_col: Color, who: String, sub: String, who_col: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_constant_override("separation", 18)
	var b: Label = Label.new()
	b.text = badge
	b.rect_min_size = Vector2(84, 0)
	b.add_color_override("font_color", badge_col)
	row.add_child(b)
	var name_lbl: Label = Label.new()
	name_lbl.text = who
	name_lbl.rect_min_size = Vector2(320, 0)
	name_lbl.add_color_override("font_color", who_col)
	row.add_child(name_lbl)
	var sub_lbl: Label = Label.new()
	sub_lbl.text = sub
	sub_lbl.add_color_override("font_color", S.MUTED)
	row.add_child(sub_lbl)
	var tail: Label = Label.new()
	tail.text = "IN LOBBY" if badge != "--" else ""
	tail.size_flags_horizontal = 3
	tail.align = Label.ALIGN_RIGHT
	tail.add_color_override("font_color", badge_col)
	row.add_child(tail)
	roster_rows.add_child(row)

func _on_status_changed(msg: String) -> void:
	status_lbl.text = "STATUS: " + msg
