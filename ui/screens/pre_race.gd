extends Control
# Quick-race track select: every track in data/tracks, laps and grid size options,
# then into the race. Career events bypass this screen (career board sets its own
# event + track and resets the quick overrides). Palette only.

const S = preload("res://ui/components/ui_style.gd")

const QUICK_EVENT: String = "res://data/events/neon_district_quick.tres"

var _tracks: Array = []        # [{path, name, env, km, laps, tip}]
var _sel: int = 0
var _laps: int = 3
var _ai: int = 5

var _rows: Array = []
var _name_l: Label
var _meta_l: Label
var _tip_l: Label
var _laps_l: Label
var _ai_l: Label
var _laps_minus: Button
var _scroll: ScrollContainer
var _start_btn: Button
var _back_btn: Button

func _ready() -> void:
	_scan_tracks()
	_build()
	# Preselect the track the game already points at.
	for i in _tracks.size():
		if str(_tracks[i]["path"]) == Game.selected_track_path:
			_sel = i
			break
	_laps = int(_tracks[_sel]["laps"])
	_refresh_detail()
	_refresh_rows()


func _scan_tracks() -> void:
	var dir: Directory = Directory.new()
	if dir.open("res://data/tracks") != OK:
		return
	dir.list_dir_begin(true, true)
	var fn: String = dir.get_next()
	while fn != "":
		if fn.ends_with(".tres"):
			var p: String = "res://data/tracks/" + fn
			var td = load(p)
			if td != null:
				_tracks.append({
					"path": p,
					"name": str(td.display_name),
					"env": str(td.environment_name),
					"km": float(td.length_meters) / 1000.0,
					"laps": int(td.default_laps),
					"tip": str(td.tip_text),
				})
		fn = dir.get_next()
	dir.list_dir_end()
	_tracks.sort_custom(self, "_sort_tracks")
	if _tracks.empty():
		_tracks.append({"path": Game.selected_track_path, "name": "Neon District - Circuit A",
			"env": "Neon District", "km": 2.52, "laps": 3, "tip": ""})

func _sort_tracks(a, b) -> bool:
	if str(a["env"]) == str(b["env"]):
		return str(a["name"]) < str(b["name"])
	return str(a["env"]) < str(b["env"])

func _mk_label(parent: Container, text: String, size: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_font_override("font", S.font(size))
	l.add_color_override("font_color", col)
	parent.add_child(l)
	return l

func _mk_button(parent: Container, text: String, w: int = 0) -> Button:
	var b: Button = Button.new()
	b.text = text
	if w > 0:
		b.rect_min_size = Vector2(w, 56)
	b.add_font_override("font", S.font(28))
	b.add_color_override("font_color", S.TEXT)
	b.add_color_override("font_color_hover", S.ORANGE_HOT)
	b.add_color_override("font_color_focus", S.ORANGE_HOT)
	b.set_script(preload("res://ui/components/OdButton.gd"))
	parent.add_child(b)
	return b

func _build() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07, 1.0)
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	margin.add_constant_override("margin_left", 72)
	margin.add_constant_override("margin_right", 72)
	margin.add_constant_override("margin_top", 44)
	margin.add_constant_override("margin_bottom", 40)
	add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_constant_override("separation", 18)
	margin.add_child(root)

	_mk_label(root, "QUICK RACE", 64, S.ORANGE_HOT)
	_mk_label(root, "SELECT TRACK", 30, S.CYAN)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_constant_override("separation", 48)
	root.add_child(cols)

	# Left: the track list.
	var scroll: ScrollContainer = ScrollContainer.new()
	_scroll = scroll
	scroll.rect_min_size = Vector2(620, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_constant_override("separation", 6)
	scroll.add_child(list)
	var last_env: String = ""
	for i in _tracks.size():
		var t: Dictionary = _tracks[i]
		if str(t["env"]) != last_env:
			last_env = str(t["env"])
			var h: Label = _mk_label(list, last_env.to_upper(), 24, S.MUTED)
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row: Button = _mk_button(list, "%s   %.2f KM" % [str(t["name"]), float(t["km"])])
		row.align = Button.ALIGN_LEFT
		# Focus/hover in blue so they never read as the gold selected row.
		row.add_color_override("font_color_hover", S.CYAN)
		row.add_color_override("font_color_focus", S.CYAN)
		row.rect_min_size = Vector2(0, 48)
		row.connect("pressed", self, "_on_row", [i])
		list.add_child(row)
		_rows.append(row)
	for i in _rows.size():
		var r: Button = _rows[i]
		r.focus_neighbour_top = _rows[(i - 1 + _rows.size()) % _rows.size()].get_path()
		r.focus_neighbour_bottom = _rows[(i + 1) % _rows.size()].get_path()

	# Right: details and options.
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_constant_override("separation", 14)
	cols.add_child(side)
	_name_l = _mk_label(side, "", 46, S.TEXT)
	_meta_l = _mk_label(side, "", 26, S.CYAN)
	_tip_l = _mk_label(side, "", 24, S.MUTED)
	_tip_l.autowrap = true

	var lap_row: HBoxContainer = HBoxContainer.new()
	lap_row.add_constant_override("separation", 16)
	side.add_child(lap_row)
	_laps_minus = _mk_button(lap_row, "-", 72)
	_laps_l = _mk_label(lap_row, "", 32, S.TEXT)
	var laps_plus: Button = _mk_button(lap_row, "+", 72)
	_laps_minus.connect("pressed", self, "_on_laps", [-1])
	laps_plus.connect("pressed", self, "_on_laps", [1])

	var ai_row: HBoxContainer = HBoxContainer.new()
	ai_row.add_constant_override("separation", 16)
	side.add_child(ai_row)
	var ai_minus: Button = _mk_button(ai_row, "-", 72)
	_ai_l = _mk_label(ai_row, "", 32, S.TEXT)
	var ai_plus: Button = _mk_button(ai_row, "+", 72)
	ai_minus.connect("pressed", self, "_on_ai", [-1])
	ai_plus.connect("pressed", self, "_on_ai", [1])

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_constant_override("separation", 16)
	side.add_child(actions)
	_start_btn = _mk_button(actions, "START RACE", 300)
	_back_btn = _mk_button(actions, "BACK", 220)
	_start_btn.connect("pressed", self, "_on_start")
	_back_btn.connect("pressed", self, "_on_back")

	# Cross-column focus: list <-> options <-> actions. Focusing the selected row
	# also makes the ScrollContainer bring it into view on open, but only after
	# the first layout, so the grab happens two frames late (see _process).
	_late_focus = 2
	for r in _rows:
		r.focus_neighbour_right = _laps_minus.get_path()
	if _rows.size() > 0:
		_laps_minus.focus_neighbour_left = _rows[0].get_path()
	_laps_minus.focus_neighbour_right = laps_plus.get_path()
	laps_plus.focus_neighbour_left = _laps_minus.get_path()
	laps_plus.focus_neighbour_right = ai_minus.get_path()
	ai_minus.focus_neighbour_left = laps_plus.get_path()
	ai_minus.focus_neighbour_right = ai_plus.get_path()
	ai_plus.focus_neighbour_left = ai_minus.get_path()
	ai_plus.focus_neighbour_right = _start_btn.get_path()
	_start_btn.focus_neighbour_left = ai_plus.get_path()
	_start_btn.focus_neighbour_bottom = _back_btn.get_path()
	_back_btn.focus_neighbour_top = _start_btn.get_path()
	_back_btn.focus_neighbour_left = ai_plus.get_path()

var _late_focus: int = -1

func _process(_dt: float) -> void:
	if _late_focus < 0:
		set_process(false)
		return
	_late_focus -= 1
	if _late_focus <= 0:
		_late_focus = -1
		set_process(false)
		if _sel < _rows.size():
			_rows[_sel].grab_focus()
			if _scroll != null:
				_scroll.scroll_vertical = max(0, int(_rows[_sel].rect_position.y) - 100)

func _on_row(i: int) -> void:
	_sel = i
	_laps = int(_tracks[i]["laps"])
	_refresh_detail()
	_refresh_rows()
	Audio.play_ui_click()

func _refresh_rows() -> void:
	for i in _rows.size():
		var hot: bool = i == _sel
		_rows[i].add_color_override("font_color", S.ORANGE_HOT if hot else S.TEXT)
		_rows[i].add_color_override("font_color_focus", S.ORANGE_HOT if hot else S.CYAN)

func _refresh_detail() -> void:
	var t: Dictionary = _tracks[_sel]
	_name_l.text = str(t["name"]).to_upper()
	_meta_l.text = "%s  |  %.2f KM" % [str(t["env"]).to_upper(), float(t["km"])]
	_tip_l.text = str(t["tip"])
	_laps_l.text = "LAPS  %d" % _laps
	_ai_l.text = "DRIVERS  %d" % (_ai + 1)

func _on_laps(d: int) -> void:
	_laps = int(clamp(_laps + d, 1, 9))
	_refresh_detail()
	Audio.play_ui_click()

func _on_ai(d: int) -> void:
	_ai = int(clamp(_ai + d, 1, 7))
	_refresh_detail()
	Audio.play_ui_click()

func _on_start() -> void:
	Game.selected_track_path = str(_tracks[_sel]["path"])
	Game.selected_event_path = QUICK_EVENT
	Game.quick_laps = _laps
	Game.quick_ai = _ai
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_back() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
