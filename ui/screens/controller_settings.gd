extends Control
# Controller settings: pad graphic in the middle, actions down both sides, click an action then move/press a
# control on the pad to bind it. Device picker, revert to default. Keyboard bindings are not touched.

const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")
const Bg = preload("res://ui/components/od_bg.gd")
const ACCENT: Color = Color(0.9098, 0.46275, 0.10196)
const BG: Color = Color(0.069, 0.069, 0.069)
const PANEL: Color = Color(0.13, 0.13, 0.13)
const INK: Color = Color(0.879, 0.879, 0.879)
const DIM: Color = Color(0.479, 0.479, 0.479)

var _listening: String = ""
var _rows: Dictionary = {}
var _status: Label
var _device_opt: OptionButton
var _no_pad: Label
var _graphic: Control
var _selected: String = ""

class PadGraphic extends Control:
	var hot: Dictionary = {}   # binding dict to highlight, {} = none
	var font: Font
	func _ready() -> void:
		rect_min_size = Vector2(520, 360)
		font = get_font("font", "Label")
	func _on(kind: String, a: int, d: int = 0) -> bool:
		if hot.empty() or hot.get("t", "") != kind:
			return false
		if kind == "button":
			return int(hot["index"]) == a
		if int(hot["axis"]) != a:
			return false
		return true
	func _ax(a: int) -> bool:
		return not hot.empty() and hot.get("t", "") == "axis" and int(hot["axis"]) == a
	func _lbl(t: String, p: Vector2, c: Color) -> void:
		draw_string(font, p - Vector2(font.get_string_size(t).x * 0.5, -5), t, c)
	func _btn(p: Vector2, r: float, idx: int, t: String) -> void:
		var on: bool = _on("button", idx)
		draw_circle(p, r, Color(1.0, 0.62, 0.16) if on else Color(0.22, 0.22, 0.22))
		draw_arc(p, r, 0, TAU, 24, Color(0.579, 0.579, 0.579), 2.0)
		_lbl(t, p, Color(0.051, 0.051, 0.051) if on else Color(0.821, 0.821, 0.821))
	func _draw() -> void:
		var c: Vector2 = rect_size * 0.5
		var body: Color = Color(0.182, 0.182, 0.182)
		var edge: Color = Color(0.529, 0.529, 0.529)
		# triggers and bumpers
		for s in [-1, 1]:
			var ax_i: int = 6 if s < 0 else 7
			var tr: Rect2 = Rect2(c + Vector2(s * 150 - 40, -150), Vector2(80, 28))
			draw_rect(tr, Color(1.0, 0.62, 0.16) if _ax(ax_i) or _on("button", ax_i) else Color(0.24, 0.24, 0.24))
			draw_rect(tr, edge, false)
			_lbl("LT" if s < 0 else "RT", tr.position + tr.size * 0.5, Color(0.906, 0.906, 0.906))
			var bb: Rect2 = Rect2(c + Vector2(s * 150 - 50, -118), Vector2(100, 18))
			draw_rect(bb, Color(1.0, 0.62, 0.16) if _on("button", 4 if s < 0 else 5) else Color(0.26, 0.26, 0.26))
			draw_rect(bb, edge, false)
			_lbl("LB" if s < 0 else "RB", bb.position + bb.size * 0.5, Color(0.906, 0.906, 0.906))
		# body
		var pts: PoolVector2Array = PoolVector2Array([
			c + Vector2(-190, -95), c + Vector2(190, -95), c + Vector2(250, -20), c + Vector2(262, 80),
			c + Vector2(230, 150), c + Vector2(170, 140), c + Vector2(110, 60), c + Vector2(-110, 60),
			c + Vector2(-170, 140), c + Vector2(-230, 150), c + Vector2(-262, 80), c + Vector2(-250, -20)])
		draw_colored_polygon(pts, body)
		draw_polyline(PoolVector2Array(Array(pts) + [pts[0]]), edge, 2.0)
		# left stick
		var ls: Vector2 = c + Vector2(-130, -35)
		var lon: bool = _ax(0) or _ax(1) or _on("button", 8)
		draw_circle(ls, 36, Color(0.11, 0.11, 0.11))
		draw_circle(ls, 26, Color(1.0, 0.62, 0.16) if lon else Color(0.281, 0.281, 0.281))
		_lbl("L", ls, Color(0.051, 0.051, 0.051) if lon else Color(0.821, 0.821, 0.821))
		# right stick
		var rs: Vector2 = c + Vector2(60, 40)
		var ron: bool = _ax(2) or _ax(3) or _on("button", 9)
		draw_circle(rs, 36, Color(0.11, 0.11, 0.11))
		draw_circle(rs, 26, Color(1.0, 0.62, 0.16) if ron else Color(0.281, 0.281, 0.281))
		_lbl("R", rs, Color(0.051, 0.051, 0.051) if ron else Color(0.821, 0.821, 0.821))
		# d-pad
		var dp: Vector2 = c + Vector2(-60, 40)
		for k in [[12, Vector2(0, -22)], [13, Vector2(0, 22)], [14, Vector2(-22, 0)], [15, Vector2(22, 0)]]:
			var r: Rect2 = Rect2(dp + k[1] - Vector2(12, 12), Vector2(24, 24))
			draw_rect(r, Color(1.0, 0.62, 0.16) if _on("button", k[0]) else Color(0.281, 0.281, 0.281))
			draw_rect(r, edge, false)
		# face buttons
		var fb: Vector2 = c + Vector2(130, -35)
		_btn(fb + Vector2(0, 28), 16, 0, "A")
		_btn(fb + Vector2(28, 0), 16, 1, "B")
		_btn(fb + Vector2(-28, 0), 16, 2, "X")
		_btn(fb + Vector2(0, -28), 16, 3, "Y")
		# back / start
		_btn(c + Vector2(-34, -35), 10, 10, "")
		_btn(c + Vector2(34, -35), 10, 11, "")
		_lbl("BACK", c + Vector2(-34, -12), Color(0.629, 0.629, 0.629))
		_lbl("START", c + Vector2(34, -12), Color(0.629, 0.629, 0.629))

func _ready() -> void:
	var bg: Control = Bg.new()
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	for s in ["margin_left", "margin_right"]:
		margin.add_constant_override(s, 64)
	for s in ["margin_top", "margin_bottom"]:
		margin.add_constant_override(s, 40)
	add_child(margin)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_constant_override("separation", 14)
	margin.add_child(root)

	var title: Label = Label.new()
	title.text = "CONTROLLER"
	title.add_font_override("font", S.font(84))
	title.add_color_override("font_color", S.TEXT)
	root.add_child(title)

	var top: HBoxContainer = HBoxContainer.new()
	root.add_child(top)
	var dl: Label = Label.new()
	dl.text = "DEVICE  "
	dl.add_font_override("font", S.font(26, false))
	dl.add_color_override("font_color", S.ORANGE)
	top.add_child(dl)
	_device_opt = OptionButton.new()
	_device_opt.rect_min_size = Vector2(420, 36)
	_device_opt.connect("item_selected", self, "_on_device_selected")
	top.add_child(_device_opt)
	_no_pad = Label.new()
	_no_pad.add_color_override("font_color", S.RED)
	_no_pad.add_font_override("font", S.font(24, false))
	top.add_child(_no_pad)

	var mid: HBoxContainer = HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_constant_override("separation", 24)
	root.add_child(mid)
	var left: VBoxContainer = VBoxContainer.new()
	left.rect_min_size = Vector2(380, 0)
	left.add_constant_override("separation", 8)
	mid.add_child(left)
	_graphic = PadGraphic.new()
	_graphic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graphic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(_graphic)
	var right: VBoxContainer = VBoxContainer.new()
	right.rect_min_size = Vector2(380, 0)
	right.add_constant_override("separation", 8)
	mid.add_child(right)

	for a in PadBindings.ACTIONS:
		var btn: Button = Button.new()
		btn.rect_min_size = Vector2(380, 44)
		btn.align = Button.ALIGN_LEFT
		btn.rect_min_size = Vector2(380, 56)
		btn.add_font_override("font", S.font(26, false))
		btn.add_color_override("font_color_focus", S.ORANGE_HOT)
		btn.add_color_override("font_color_hover", S.ORANGE_HOT)
		btn.add_stylebox_override("normal", _sb(false))
		btn.add_stylebox_override("hover", _sb(true))
		btn.add_stylebox_override("pressed", _sb(true))
		btn.add_stylebox_override("focus", _sb(true))
		btn.connect("pressed", self, "_start_listen", [a[0]])
		btn.connect("focus_entered", self, "_select", [a[0]])
		btn.connect("mouse_entered", self, "_select", [a[0]])
		(left if a[2] == 0 else right).add_child(btn)
		_rows[a[0]] = btn

	_status = Label.new()
	_status.add_color_override("font_color", S.MUTED)
	_status.add_font_override("font", S.font(24, false))
	root.add_child(_status)
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_constant_override("separation", 16)
	root.add_child(foot)
	var rev: Button = Act.new()
	rev.setup("REVERT TO DEFAULT", "outline")
	rev.rect_min_size = Vector2(380, 70)
	rev.connect("pressed", self, "_on_revert")
	foot.add_child(rev)
	var back: Button = Act.new()
	back.setup("BACK", "primary")
	back.rect_min_size = Vector2(260, 70)
	back.connect("pressed", self, "_on_back")
	foot.add_child(back)

	PadBindings.connect("bindings_changed", self, "_refresh")
	_refresh()
	_rows[PadBindings.ACTIONS[0][0]].grab_focus()

func _sb(hot: bool) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = S.CARD_HOT if hot else S.CARD
	b.border_color = S.ORANGE if hot else Color(0.28, 0.28, 0.28)
	b.border_width_left = 6 if hot else 3
	b.border_width_bottom = 2
	b.content_margin_left = 18
	return b

func _refresh() -> void:
	var pads: Array = PadBindings.connected_pads()
	_device_opt.clear()
	if pads.empty():
		_device_opt.add_item("No controller connected")
		_device_opt.disabled = true
		_no_pad.text = "  Plug in or pair a controller to rebind. Current bindings are still shown."
	else:
		_device_opt.disabled = false
		_no_pad.text = ""
		var sel: int = 0
		for i in range(pads.size()):
			_device_opt.add_item("%d: %s" % [pads[i], Input.get_joy_name(pads[i])], pads[i])
			if pads[i] == PadBindings.device:
				sel = i
		_device_opt.select(sel)
		PadBindings.device = pads[sel]
	for a in PadBindings.ACTIONS:
		var key: String = a[0]
		var txt: String = a[1] + "    " + PadBindings.binding_text(key)
		if _listening == key:
			txt = a[1] + "    ...move or press a control"
		_rows[key].text = txt
		_rows[key].add_color_override("font_color", S.ORANGE_HOT if _listening == key else S.TEXT)
	_update_graphic()

func _select(action: String) -> void:
	if _listening != "":
		return
	_selected = action
	_update_graphic()

func _update_graphic() -> void:
	var act: String = _listening if _listening != "" else _selected
	_graphic.hot = PadBindings.current.get(act, {}) if act != "" else {}
	_graphic.update()

func _on_device_selected(idx: int) -> void:
	PadBindings.device = _device_opt.get_item_id(idx)

func _start_listen(action: String) -> void:
	if PadBindings.connected_pads().empty():
		_status.text = "No controller connected. Plug one in, then pick an action to rebind."
		return
	_listening = action
	_status.text = "Move a stick, pull a trigger or press a button. Esc cancels."
	_refresh()

func _input(event: InputEvent) -> void:
	if _listening == "":
		return
	if event is InputEventKey and event.pressed and event.scancode == KEY_ESCAPE:
		get_tree().set_input_as_handled()
		_listening = ""
		_status.text = "Cancelled."
		_refresh()
		return
	if (event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.device == PadBindings.device:
		var b: Dictionary = PadBindings.event_to_binding(event)
		if b.empty():
			return
		get_tree().set_input_as_handled()
		var act: String = _listening
		_listening = ""
		var stolen: String = PadBindings.bind(act, b)
		_status.text = "Bound %s to %s." % [act.replace("_", " ").to_upper(), PadBindings.binding_text(act)]
		if stolen != "":
			_status.text += " %s was using it and is now unbound." % stolen.replace("_", " ").to_upper()
		_refresh()

func _on_revert() -> void:
	_listening = ""
	PadBindings.reset_defaults()
	_status.text = "Controller bindings reset to default. Keyboard bindings were not changed."
	_refresh()

func _on_back() -> void:
	SceneLoader.change_scene("res://ui/screens/SettingsScreen.tscn")
