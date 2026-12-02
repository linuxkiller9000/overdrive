extends Control

const ACTIONS: Array = [
	"accelerate", "brake", "steer_left", "steer_right",
	"handbrake", "nitro", "fire", "fire_back",
	"cycle_powerup", "look_back", "camera_cycle", "pause"
]

onready var list_box: VBoxContainer = $Margin/VBox/Scroll/ActionList
onready var status_lbl: Label = $Margin/VBox/StatusLabel
onready var back_btn: Button = $Margin/VBox/Footer/BackButton

var _listening_action: String = ""
var _buttons: Dictionary = {}

func _ready() -> void:
	for act in ACTIONS:
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.rect_min_size = Vector2(260, 36)
		lbl.text = act.to_upper()
		row.add_child(lbl)

		var btn: Button = Button.new()
		btn.rect_min_size = Vector2(280, 36)
		btn.text = _describe_action(act)
		btn.connect("pressed", self, "_start_rebind", [act])
		row.add_child(btn)
		list_box.add_child(row)
		_buttons[act] = btn
	back_btn.grab_focus()

func _describe_action(act: String) -> String:
	var parts: Array = []
	for e in InputMap.get_action_list(act):
		if e is InputEventKey:
			parts.append("Key:" + OS.get_scancode_string(e.scancode))
		elif e is InputEventJoypadButton:
			parts.append("PadBtn:%d" % e.button_index)
	return " / ".join(parts) if not parts.empty() else "Unbound"

func _start_rebind(act: String) -> void:
	_listening_action = act
	status_lbl.text = "PRESS ANY KEY OR GAMEPAD BUTTON FOR %s..." % act.to_upper()

func _input(event: InputEvent) -> void:
	if _listening_action == "":
		return
	if (event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		get_tree().set_input_as_handled()
		var device_key: String = "gamepad" if event is InputEventJoypadButton else "keyboard"
		InputMap.action_add_event(_listening_action, event)
		if not Settings.input_overrides.has(device_key):
			Settings.input_overrides[device_key] = {}
		Settings.input_overrides[device_key][_listening_action] = event.as_text()
		Settings.save_settings()
		_buttons[_listening_action].text = _describe_action(_listening_action)
		status_lbl.text = "SAVED %s (%s)." % [_listening_action.to_upper(), device_key]
		_listening_action = ""

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/SettingsScreen.tscn")
