extends Node
# Gamepad (joypad) bindings for the driving actions. Keyboard bindings are never touched.
# Defaults are whatever project.godot defines for joypad events; overrides persist to user://pad_bindings.json.

signal bindings_changed()

const SAVE_PATH: String = "user://pad_bindings.json"

# action, label, shown in which column (0 left, 1 right)
const ACTIONS: Array = [
	["steer_left", "STEER LEFT", 0],
	["steer_right", "STEER RIGHT", 0],
	["accelerate", "THROTTLE", 0],
	["brake", "BRAKE / REVERSE", 0],
	["handbrake", "HANDBRAKE", 1],
	["nitro", "NITRO", 1],
	["camera_cycle", "CAMERA", 1],
	["look_back", "LOOK BACK", 1],
	["respawn", "RESPAWN", 1],
	["fire", "FIRE POWER-UP", 0],
	["fire_back", "FIRE BACKWARD", 0],
	["cycle_powerup", "SWITCH POWER-UP", 0],
	["pause", "PAUSE", 1],
]

const BUTTON_NAMES: Dictionary = {
	0: "A", 1: "B", 2: "X", 3: "Y", 4: "LB", 5: "RB", 6: "LT", 7: "RT",
	8: "L3 (left stick click)", 9: "R3 (right stick click)", 10: "Back", 11: "Start",
	12: "D-Pad Up", 13: "D-Pad Down", 14: "D-Pad Left", 15: "D-Pad Right",
}
const AXIS_NAMES: Dictionary = {
	0: "Left Stick X", 1: "Left Stick Y", 2: "Right Stick X", 3: "Right Stick Y",
	6: "Left Trigger", 7: "Right Trigger",
}

var defaults: Dictionary = {}   # action -> binding dict (or {} when no pad default)
var current: Dictionary = {}    # action -> binding dict
var device: int = 0             # pad used for capture on the settings screen

func _ready() -> void:
	_ensure_actions()
	for a in ACTIONS:
		defaults[a[0]] = _read_from_map(a[0])
	current = defaults.duplicate(true)
	_load()
	apply_all()
	Input.connect("joy_connection_changed", self, "_on_joy_changed")

func _ensure_actions() -> void:
	# respawn did not exist in project.godot: R on keyboard, L3 on pad (Y is the power-up switch)
	if not InputMap.has_action("respawn"):
		InputMap.add_action("respawn")
		var k: InputEventKey = InputEventKey.new()
		k.scancode = KEY_R
		InputMap.action_add_event("respawn", k)
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = 8
		InputMap.action_add_event("respawn", b)

func _read_from_map(action: String) -> Dictionary:
	if not InputMap.has_action(action):
		return {}
	for e in InputMap.get_action_list(action):
		if e is InputEventJoypadButton:
			return {"t": "button", "index": e.button_index}
		if e is InputEventJoypadMotion:
			return {"t": "axis", "axis": e.axis, "dir": 1 if e.axis_value >= 0.0 else -1}
	return {}

func _make_event(b: Dictionary) -> InputEvent:
	if b.get("t", "") == "button":
		var e: InputEventJoypadButton = InputEventJoypadButton.new()
		e.button_index = int(b["index"])
		return e
	if b.get("t", "") == "axis":
		var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
		m.axis = int(b["axis"])
		m.axis_value = 1.0 if int(b.get("dir", 1)) >= 0 else -1.0
		return m
	return null

func apply_action(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.get_action_list(action):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			InputMap.action_erase_event(action, e)
	var ne: InputEvent = _make_event(current.get(action, {}))
	if ne != null:
		InputMap.action_add_event(action, ne)

func apply_all() -> void:
	for a in ACTIONS:
		apply_action(a[0])
	emit_signal("bindings_changed")

func binding_text(action: String) -> String:
	var b: Dictionary = current.get(action, {})
	if b.empty():
		return "Unbound"
	if b["t"] == "button":
		return str(BUTTON_NAMES.get(int(b["index"]), "Button %d" % int(b["index"])))
	var n: String = str(AXIS_NAMES.get(int(b["axis"]), "Axis %d" % int(b["axis"])))
	if int(b["axis"]) in [6, 7]:
		return n
	var d: String = ""
	match int(b["axis"]):
		0, 2:
			d = " Right" if int(b["dir"]) > 0 else " Left"
		_:
			d = " Down" if int(b["dir"]) > 0 else " Up"
	return n.replace(" X", "").replace(" Y", "") + d

# Turn a raw input event into a binding dict, or {} if it is not a usable pad input.
func event_to_binding(ev: InputEvent) -> Dictionary:
	if ev is InputEventJoypadButton and ev.pressed:
		return {"t": "button", "index": ev.button_index}
	if ev is InputEventJoypadMotion and abs(ev.axis_value) > 0.65:
		var ax: int = ev.axis
		if ax in [6, 7]:
			if ev.axis_value > 0.0:
				return {"t": "axis", "axis": ax, "dir": 1}
			return {}
		return {"t": "axis", "axis": ax, "dir": 1 if ev.axis_value > 0.0 else -1}
	return {}

# Returns the action that previously held this input (now unbound), or "".
func bind(action: String, b: Dictionary) -> String:
	var stolen: String = ""
	for a in ACTIONS:
		if a[0] != action and _same(current.get(a[0], {}), b):
			current[a[0]] = {}
			apply_action(a[0])
			stolen = a[0]
	current[action] = b
	apply_action(action)
	_save()
	emit_signal("bindings_changed")
	return stolen

func _same(x: Dictionary, y: Dictionary) -> bool:
	if x.empty() or y.empty() or x.get("t", "") != y.get("t", ""):
		return false
	if x["t"] == "button":
		return int(x["index"]) == int(y["index"])
	return int(x["axis"]) == int(y["axis"]) and int(x.get("dir", 1)) == int(y.get("dir", 1))

func reset_defaults() -> void:
	current = defaults.duplicate(true)
	apply_all()
	var d: Directory = Directory.new()
	if d.file_exists(SAVE_PATH):
		d.remove(SAVE_PATH)

func connected_pads() -> Array:
	return Input.get_connected_joypads()

func _on_joy_changed(id: int, connected: bool) -> void:
	if not connected and id == device:
		var pads: Array = connected_pads()
		device = pads[0] if pads.size() > 0 else 0
	emit_signal("bindings_changed")

func _save() -> void:
	var f: File = File.new()
	if f.open(SAVE_PATH, File.WRITE) == OK:
		f.store_string(to_json({"version": 1, "bind": current}))
		f.close()

func _load() -> void:
	var f: File = File.new()
	if not f.file_exists(SAVE_PATH) or f.open(SAVE_PATH, File.READ) != OK:
		return
	var parsed = parse_json(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("bind"):
		return
	for a in ACTIONS:
		if parsed["bind"].has(a[0]) and typeof(parsed["bind"][a[0]]) == TYPE_DICTIONARY:
			var b: Dictionary = parsed["bind"][a[0]]
			if b.empty() or (b.has("t") and (b.has("index") or b.has("axis"))):
				var nb: Dictionary = {}
				if not b.empty():
					nb["t"] = str(b["t"])
					if b.has("index"):
						nb["index"] = int(b["index"])
					if b.has("axis"):
						nb["axis"] = int(b["axis"])
						nb["dir"] = int(b.get("dir", 1))
				current[a[0]] = nb
