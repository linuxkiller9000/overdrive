extends Control
const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")
const Bg = preload("res://ui/components/od_bg.gd")
const CarPainter = preload("res://vehicle/car_painter.gd")

onready var driver_badge: Label = $SafeMargin/VBox/Footer/DriverBadge
onready var stats_label: Label = $SafeMargin/VBox/Header/PlayerStats
onready var quick_race_btn: Button = $SafeMargin/VBox/MenuButtons/QuickRaceButton
onready var turntable: Spatial = $GarageBackdrop/Viewport/GarageStage/CarTurntable

func _ready() -> void:
	print("[Boot] MainMenu reached")
	if File.new().file_exists("user://gate_run"):
		preload("res://autoload/boot_selfcheck.gd").run()
		get_tree().quit()
	driver_badge.text = "DRIVER: %s | ADAPTER: %s" % [GLCheck.driver_name, GLCheck.adapter_name]
	stats_label.text = "LVL %d  |  XP %d  |  CR %d" % [
		Progression.get_level(), Progression.get_xp(), Progression.get_credits()
	]
	_build_ui()
	quick_race_btn.grab_focus()
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")
	print("[MainMenu] Phase 1 Main Hub ready.")
	if Game.is_smoke_test:
		print("[MainMenu] Smoke test passed. Exiting cleanly.")
		var timer: SceneTreeTimer = get_tree().create_timer(0.5)
		timer.connect("timeout", self, "_on_smoke_exit")
	elif Game.is_auto_race_test:
		SceneLoader.change_scene("res://race/Race.tscn")

func _process(delta: float) -> void:
	if turntable != null:
		turntable.rotate_y(delta * 0.35)

func _on_smoke_exit() -> void:
	get_tree().quit(0)

func _on_QuickRaceButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/PreRace.tscn")

func _on_GarageButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/Garage.tscn")

func _on_SettingsButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/SettingsScreen.tscn")

func _on_QuitButton_pressed() -> void:
	get_tree().quit(0)

func _on_CareerButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/CareerMap.tscn")

func _build_ui() -> void:
	$SafeMargin.visible = false
	var bg: Control = Bg.new()
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(bg)
	move_child(bg, 0)
	var vp: Viewport = $GarageBackdrop/Viewport
	vp.transparent_bg = true
	$GarageBackdrop/Viewport/GarageStage/WorldEnvironment.environment.background_mode = Environment.BG_CLEAR_COLOR
	var ps: PackedScene = load("res://cars_branded/aventador/aventador.glb") as PackedScene
	if ps != null:
		turntable.get_node("VortexRS").visible = false
		var car: Spatial = ps.instance()
		turntable.add_child(car)
		# Raw GLB is lime; the menu car wears the brand gold like the garage.
		var meshes: Array = []
		CarPainter.collect_meshes(car, meshes)
		CarPainter.apply(meshes, "aventador", Color("#D4AF37"), 0.35, 0.20, 0.34, car)
	var m: MarginContainer = MarginContainer.new()
	m.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	m.add_constant_override("margin_left", 110)
	m.add_constant_override("margin_right", 110)
	m.add_constant_override("margin_top", 60)
	m.add_constant_override("margin_bottom", 60)
	add_child(m)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_constant_override("separation", 18)
	m.add_child(v)
	var t: Label = Label.new()
	t.text = "OVERDRIVE"
	t.add_font_override("font", S.font(130))
	t.add_color_override("font_color", S.TEXT)
	v.add_child(t)
	var sub: Label = Label.new()
	sub.text = "ARCADE COMBAT RACING"
	sub.add_font_override("font", S.font(30))
	sub.add_color_override("font_color", S.ORANGE)
	v.add_child(sub)
	var sp: Control = Control.new()
	sp.rect_min_size = Vector2(0, 40)
	v.add_child(sp)
	var items: Array = [["QUICK RACE", "primary", "_on_QuickRaceButton_pressed"], ["CAREER", "outline", "_on_CareerButton_pressed"], ["GARAGE", "outline", "_on_GarageButton_pressed"], ["SETTINGS", "ghost", "_on_SettingsButton_pressed"], ["EXIT", "ghost", "_on_QuitButton_pressed"]]
	var first: Button = null
	for it in items:
		var b: Button = Act.new()
		b.setup(it[0], it[1])
		b.rect_min_size = Vector2(420, 78)
		b.size_flags_horizontal = 0
		b.connect("pressed", self, it[2])
		v.add_child(b)
		if first == null:
			first = b
	quick_race_btn = first
	var st: Label = Label.new()
	st.text = stats_label.text
	st.add_font_override("font", S.font(30, false))
	st.add_color_override("font_color", S.CYAN)
	st.set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	st.margin_left = -700
	st.margin_right = -110
	st.margin_top = 60
	st.align = Label.ALIGN_RIGHT
	add_child(st)
	# In-game updater card (hidden unless a release carries a patch we lack).
	var banner: Control = load("res://ui/components/update_banner.gd").new()
	add_child(banner)
	banner.margin_top = 152.0
	banner.margin_bottom = 152.0 + 196.0
	var ver: Label = Label.new()
	var patch_tag: String = Updater.installed_tag
	ver.text = "v%s" % Updater.APP_VERSION
	if patch_tag != "":
		ver.text = "v%s  +  PATCH %s" % [Updater.APP_VERSION, patch_tag]
	ver.add_font_override("font", S.font(20, false))
	ver.add_color_override("font_color", S.MUTED)
	ver.set_anchors_and_margins_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.margin_left = -700
	ver.margin_right = -110
	ver.margin_top = -54
	ver.margin_bottom = -22
	ver.align = Label.ALIGN_RIGHT
	add_child(ver)
