extends Control
# Arcade-styled settings. Same Settings fields and handlers as before; only the presentation changed.
const S = preload("res://ui/components/ui_style.gd")
const Row = preload("res://ui/components/od_row.gd")
const Tile = preload("res://ui/components/od_tile.gd")
const Act = preload("res://ui/components/od_action.gd")
const Bg = preload("res://ui/components/od_bg.gd")

var tiles: Array = []
var shadow_tiles: Array = []
var vsync_chk: Button
var blur_chk: Button
var shake_chk: Button
var assist_chk: Button
var respawn_chk: Button
var debug_chk: Button
var apply_btn: Button
var controller_btn: Button
var back_btn: Button

func _ready() -> void:
	var bg: Control = Bg.new()
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(bg)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	for s in ["left", "right"]:
		m.add_constant_override("margin_" + s, 110)
	m.add_constant_override("margin_top", 28)
	m.add_constant_override("margin_bottom", 30)
	add_child(m)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_constant_override("separation", 12)
	m.add_child(v)

	# header
	var head: HBoxContainer = HBoxContainer.new()
	head.add_constant_override("separation", 22)
	v.add_child(head)
	var t: Label = Label.new()
	t.text = "SETTINGS"
	t.add_font_override("font", S.font(70))
	t.add_color_override("font_color", S.TEXT)
	head.add_child(t)
	var sub: Label = Label.new()
	sub.text = "GRAPHICS  /  GAMEPLAY"
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	sub.add_font_override("font", S.font(28))
	sub.add_color_override("font_color", S.ORANGE)
	head.add_child(sub)

	v.add_child(_section("GRAPHICS PRESET"))
	var tr: HBoxContainer = HBoxContainer.new()
	tr.add_constant_override("separation", 22)
	v.add_child(tr)
	var grp: ButtonGroup = ButtonGroup.new()
	var names: Array = ["LOW", "MEDIUM", "HIGH"]
	var subs: Array = ["GL 2.1  /  720p", "1080p", "1080p  /  all effects"]
	for i in range(3):
		var tl: Button = Tile.new()
		tl.setup(names[i], subs[i], grp)
		tr.add_child(tl)
		tiles.append(tl)
	tiles[clamp(Settings.quality_preset, 0, 2)].pressed = true

	v.add_child(_section("SHADOWS"))
	var sr: HBoxContainer = HBoxContainer.new()
	sr.add_constant_override("separation", 22)
	v.add_child(sr)
	var sgrp: ButtonGroup = ButtonGroup.new()
	var snames: Array = ["OFF", "LOW", "HIGH"]
	var ssubs: Array = ["fastest", "one shadow split", "as the track ships"]
	for i in range(3):
		var st: Button = Tile.new()
		st.setup(snames[i], ssubs[i], sgrp)
		sr.add_child(st)
		shadow_tiles.append(st)
	shadow_tiles[clamp(Settings.shadow_quality, 0, 2)].pressed = true

	v.add_child(_section("DISPLAY & FEEL"))
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_constant_override("hseparation", 26)
	g.add_constant_override("vseparation", 8)
	v.add_child(g)
	vsync_chk = _row(g, "vsync", "VSYNC", "Lock to the display refresh", Settings.vsync)
	blur_chk = _row(g, "blur", "SPEED BLUR", "Radial blur at speed (Medium / High)", Settings.motion_blur)
	shake_chk = _row(g, "shake", "CAMERA SHAKE", "Impacts and rough surfaces", Settings.camera_shake)
	assist_chk = _row(g, "assist", "ARCADE ASSIST", "Auto-accelerate", Settings.assist_mode)
	respawn_chk = _row(g, "respawn", "RESPAWN", "Off: destroyed means out of the race", Settings.respawn_after_destroy)
	debug_chk = _row(g, "debug", "AUDIO DEBUG", "Race HUD shows audio state and bus levels", Settings.audio_debug)

	var sp: Control = Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var ab: HBoxContainer = HBoxContainer.new()
	ab.add_constant_override("separation", 26)
	v.add_child(ab)
	apply_btn = Act.new()
	apply_btn.setup("APPLY & SAVE", "primary")
	apply_btn.rect_min_size = Vector2(420, 84)
	controller_btn = Act.new()
	controller_btn.setup("CONTROLLER", "outline")
	back_btn = Act.new()
	back_btn.setup("BACK", "ghost")
	ab.add_child(apply_btn)
	ab.add_child(controller_btn)
	ab.add_child(back_btn)
	apply_btn.connect("pressed", self, "_on_ApplyButton_pressed")
	controller_btn.connect("pressed", self, "_on_ControllerButton_pressed")
	back_btn.connect("pressed", self, "_on_BackButton_pressed")
	back_btn.grab_focus()

func _section(txt: String) -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_constant_override("separation", 14)
	var bar: ColorRect = ColorRect.new()
	bar.color = S.ORANGE
	bar.rect_min_size = Vector2(8, 30)
	h.add_child(bar)
	var l: Label = Label.new()
	l.text = txt
	l.add_font_override("font", S.font(30))
	l.add_color_override("font_color", S.TEXT)
	h.add_child(l)
	return h

func _row(parent: Node, kind: String, title: String, desc: String, on: bool) -> Button:
	var r: Button = Row.new()
	r.setup(kind, title, desc, true)
	r.pressed = on
	parent.add_child(r)
	return r

func _selected_preset() -> int:
	for i in range(tiles.size()):
		if tiles[i].pressed:
			return i
	return Settings.quality_preset

func _on_ApplyButton_pressed() -> void:
	Settings.quality_preset = _selected_preset()
	for i in range(shadow_tiles.size()):
		if shadow_tiles[i].pressed:
			Settings.shadow_quality = i
	Settings.vsync = vsync_chk.pressed
	Settings.motion_blur = blur_chk.pressed
	Settings.camera_shake = shake_chk.pressed
	Settings.assist_mode = assist_chk.pressed
	Settings.respawn_after_destroy = respawn_chk.pressed
	Settings.audio_debug = debug_chk.pressed
	Settings.apply_settings()
	Settings.save_settings()

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _on_ControllerButton_pressed() -> void:
	Audio.play_ui_click()
	SceneLoader.change_scene("res://ui/screens/ControllerSettings.tscn")
