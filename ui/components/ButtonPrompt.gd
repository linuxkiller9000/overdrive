class_name ButtonPrompt
extends Label

export(String) var action_name: String = "nitro"
var using_gamepad: bool = false

const GAMEPAD_GLYPHS: Dictionary = {
	"accelerate": "[RT]", "brake": "[LT]", "steer_left": "[LS-L]", "steer_right": "[LS-R]",
	"handbrake": "[X]", "nitro": "[A]", "fire": "[RB]", "fire_back": "[LB]",
	"cycle_powerup": "[Y]", "look_back": "[R3]", "camera_cycle": "[L3]", "pause": "[START]"
}

func _ready() -> void:
	_refresh_text()

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.3):
		if not using_gamepad:
			using_gamepad = true
			_refresh_text()
	elif event is InputEventKey and event.pressed:
		if using_gamepad:
			using_gamepad = false
			_refresh_text()

func _refresh_text() -> void:
	if using_gamepad:
		text = str(GAMEPAD_GLYPHS.get(action_name, "[BTN]"))
		return
	var evs: Array = InputMap.get_action_list(action_name)
	for e in evs:
		if e is InputEventKey:
			text = "[%s]" % OS.get_scancode_string(e.scancode)
			return
	text = "[KEY]"
