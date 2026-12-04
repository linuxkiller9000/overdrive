extends Control
# Real pause menu: Escape / pad Start / the touch PAUSE button freeze the race and show
# RESUME / RESTART / QUIT TO MAIN HUB. Processes while the tree is paused. Palette only.

const S = preload("res://ui/components/ui_style.gd")

var _dim: ColorRect
var _title: Label
var _resume: Button
var _restart: Button
var _quit: Button
var _open: bool = false

func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	visible = false

	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.02, 0.03, 0.82)
	_dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(_dim)

	_title = Label.new()
	_title.text = "PAUSED"
	_title.add_font_override("font", S.font(84))
	_title.add_color_override("font_color", S.ORANGE_HOT)
	_title.anchor_left = 0.5
	_title.anchor_right = 0.5
	_title.margin_left = -220.0
	_title.margin_right = 220.0
	_title.margin_top = 140.0
	_title.align = Label.ALIGN_CENTER
	add_child(_title)

	var box: VBoxContainer = VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.margin_left = -180.0
	box.margin_right = 180.0
	box.margin_top = -40.0
	box.margin_bottom = 200.0
	box.add_constant_override("separation", 18)
	add_child(box)

	_resume = _mk_button(box, "RESUME")
	_restart = _mk_button(box, "RESTART RACE")
	_quit = _mk_button(box, "QUIT TO MAIN HUB")

	# Circular pad/keyboard focus.
	_resume.focus_neighbour_top = _quit.get_path()
	_resume.focus_neighbour_bottom = _restart.get_path()
	_restart.focus_neighbour_top = _resume.get_path()
	_restart.focus_neighbour_bottom = _quit.get_path()
	_quit.focus_neighbour_top = _restart.get_path()
	_quit.focus_neighbour_bottom = _resume.get_path()

	_resume.connect("pressed", self, "_on_resume")
	_restart.connect("pressed", self, "_on_restart")
	_quit.connect("pressed", self, "_on_quit")

func _mk_button(parent: Container, label: String) -> Button:
	var b: Button = Button.new()
	b.text = label
	b.rect_min_size = Vector2(360, 64)
	b.add_font_override("font", S.font(34))
	b.add_color_override("font_color", S.TEXT)
	b.add_color_override("font_color_hover", S.ORANGE_HOT)
	b.add_color_override("font_color_focus", S.ORANGE_HOT)
	b.set_script(preload("res://ui/components/OdButton.gd"))
	parent.add_child(b)
	return b

func _input(event) -> void:
	if event.is_action_pressed("pause"):
		if _open:
			_close()
		else:
			_open_menu()
		get_tree().set_input_as_handled()

func _open_menu() -> void:
	_open = true
	get_tree().paused = true
	visible = true
	# a thumb still on GAS when the menu opens must not keep the throttle down
	for n in get_tree().get_nodes_in_group("touch_controls"):
		if n.has_method("drop_all"):
			n.drop_all()
	_resume.grab_focus()
	Audio.play_ui_click()

func _close() -> void:
	_open = false
	get_tree().paused = false
	visible = false
	Audio.play_ui_back()

func _on_resume() -> void:
	_close()

func _on_restart() -> void:
	get_tree().paused = false
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_quit() -> void:
	get_tree().paused = false
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _exit_tree() -> void:
	if _open:
		get_tree().paused = false
