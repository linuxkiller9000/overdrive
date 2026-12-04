extends Control
# On-screen driving controls, only ever visible on a touchscreen device (or after the
# first screen touch this session). Analog state goes to the TouchInput autoload, which
# the vehicle ORs over keyboard/gamepad; edge buttons (FIRE / NITRO / PAUSE) are sent as
# real InputEventActions so the vehicle's normal action handling sees them.
# Palette only: gold, black, white, red, orange, blue.

const S = preload("res://ui/components/ui_style.gd")

var _font: DynamicFont
var _font_sm: DynamicFont
var _touches: Dictionary = {}   # touch index -> zone name
var _active: Dictionary = {}    # zone name -> true
var _forced: bool = false       # /tmp debug or first touch this session

const ZONES := ["steer_l", "steer_r", "throttle", "brake", "nitro", "fire", "handbrake", "pause"]

func _ready() -> void:
	# a new race must never inherit a pinned pedal from the last one
	TouchInput.reset()
	add_to_group("touch_controls")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = S.font(34)
	_font_sm = S.font(22)
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	visible = OS.has_touchscreen_ui_hint()
	set_process_input(true)

func _rects() -> Dictionary:
	var w: float = rect_size.x
	var h: float = rect_size.y
	return {
		"steer_l": Rect2(30, h - 280, 190, 240),
		"steer_r": Rect2(240, h - 280, 190, 240),
		"throttle": Rect2(w - 230, h - 420, 190, 240),
		"brake": Rect2(w - 230, h - 160, 190, 120),
		"nitro": Rect2(w - 470, h - 240, 120, 120),
		"fire": Rect2(w - 630, h - 190, 120, 120),
		"handbrake": Rect2(w - 470, h - 380, 120, 110),
		"pause": Rect2(w - 130, 24, 106, 60),
	}

func _hit(p: Vector2) -> String:
	var r: Dictionary = _rects()
	for z in ZONES:
		if r[z].has_point(p):
			return z
	return ""

func _apply() -> void:
	TouchInput.steer_target = (1.0 if _active.has("steer_r") else 0.0) - (1.0 if _active.has("steer_l") else 0.0)
	TouchInput.throttle_target = 1.0 if _active.has("throttle") else 0.0
	var had_brake: bool = TouchInput.brake_target > 0.0
	TouchInput.brake_target = 1.0 if _active.has("brake") else 0.0
	if TouchInput.brake_target > 0.0 and not had_brake:
		TouchInput.note_brake_press()
	TouchInput.handbrake = _active.has("handbrake")

func _edge_action(zone: String, pressed: bool) -> void:
	var action: String = ""
	match zone:
		"fire": action = "fire"
		"nitro": action = "nitro"
		"pause": action = "pause"
	if action == "":
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	get_tree().input_event(ev)

func _press_zone(zone: String) -> void:
	if zone == "":
		return
	_active[zone] = true
	if zone == "fire" or zone == "nitro" or zone == "pause":
		_edge_action(zone, true)
	else:
		_apply()
	update()

func _release_zone(zone: String) -> void:
	if zone == "" or not _active.has(zone):
		return
	_active.erase(zone)
	if zone == "fire" or zone == "nitro" or zone == "pause":
		_edge_action(zone, false)
	else:
		_apply()
	update()

# A finger that goes down and never comes up - the app loses focus to a call or a
# notification, or the pause menu opens mid-corner - would leave the car driving
# itself. Drop every held zone whenever the surface stops being touched for real.
func drop_all() -> void:
	if _touches.empty() and _active.empty():
		TouchInput.reset()
		return
	_touches.clear()
	_active.clear()
	TouchInput.reset()
	update()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_FOCUS_OUT:
		drop_all()

func _input(event) -> void:
	if event is InputEventScreenTouch:
		if not visible:
			visible = true   # first touch this session: the controls appear
		if event.pressed:
			var z: String = _hit(event.position)
			if z != "":
				_touches[event.index] = z
				_press_zone(z)
		else:
			var z2: String = _touches.get(event.index, "")
			_touches.erase(event.index)
			_release_zone(z2)
	elif event is InputEventScreenDrag:
		# sliding between the steer zones follows the finger
		var prev: String = _touches.get(event.index, "")
		if prev == "steer_l" or prev == "steer_r":
			var z3: String = _hit(event.position)
			if z3 != prev:
				_release_zone(prev)
				if z3 == "steer_l" or z3 == "steer_r":
					_touches[event.index] = z3
					_press_zone(z3)
				else:
					_touches.erase(event.index)

func _draw() -> void:
	if not visible and not _forced:
		return
	var r: Dictionary = _rects()
	_btn(r["steer_l"], "<", _active.has("steer_l"), S.TEXT)
	_btn(r["steer_r"], ">", _active.has("steer_r"), S.TEXT)
	_btn(r["throttle"], "GAS", _active.has("throttle"), Color("#E8761A"))
	_btn(r["brake"], "BRAKE", _active.has("brake"), Color("#D42A1E"))
	_btn(r["nitro"], "N2O", _active.has("nitro"), Color("#1E5AC8"))
	_btn(r["fire"], "FIRE", _active.has("fire"), Color("#D42A1E"))
	_btn(r["handbrake"], "HB", _active.has("handbrake"), Color("#D4AF37"))
	_btn(r["pause"], "I I", false, Color("#F2F2F2"))

func _btn(r: Rect2, label: String, on: bool, col: Color) -> void:
	var fill: Color = Color(col.r, col.g, col.b, 0.30 if on else 0.08)
	var edge: Color = Color(col.r, col.g, col.b, 0.85 if on else 0.40)
	draw_rect(r, fill)
	draw_rect(r, edge, false, 3.0)
	var f: DynamicFont = _font if r.size.y >= 140 else _font_sm
	var ts: Vector2 = f.get_string_size(label)
	draw_string(f, r.position + (r.size - ts) * 0.5 + Vector2(0, ts.y * 0.35), label, col)
