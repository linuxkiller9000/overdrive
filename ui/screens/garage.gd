extends Control
# Blur-style garage: a dark showroom, one car on a lit turntable, floating type
# and floating bars. No boxed panels. Reads the same roster the race grid reads
# (CarRoster), so the garage can never show a car the grid does not have.

const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")
const CarRoster = preload("res://core/car_roster.gd")
const CarPainter = preload("res://vehicle/car_painter.gd")
const CustomParts = preload("res://vehicle/custom_parts.gd")
const CustomizePanel = preload("res://ui/components/customize_panel.gd")

var cars: Array = []
var idx: int = 0
var car: CarData = null

var _stage_root: Spatial
var _pivot: Spatial
var _cam: Camera
var _model: Spatial = null
var _model_for: String = ""
var _spin: float = 0.0
var _can_draw: bool = false

var _name_l: Label
var _maker_l: Label
var _class_l: Label
var _rank_l: Label
var _rank_caption: Label
var _state_l: Label
var _credits_l: Label
var _bp_l: Label
var _bars: Array = []
var _dots: Control

func _ready() -> void:
	_can_draw = VisualServer.get_video_adapter_name() != ""
	_build_stage()
	cars = CarRoster.all()
	if cars.empty():
		# data/cars fallback so the screen is never empty
		var d := Directory.new()
		if d.open("res://data/cars") == OK:
			d.list_dir_begin(true, true)
			var f: String = d.get_next()
			while f != "":
				if f.ends_with(".tres"):
					var c: CarData = load("res://data/cars/" + f) as CarData
					if c != null:
						cars.append(c)
				f = d.get_next()
			d.list_dir_end()
	idx = _index_of_selected()
	if _can_draw:
		_build_ui()
	_apply_car()
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")

func _index_of_selected() -> int:
	for i in range(cars.size()):
		var c: CarData = cars[i]
		if c == null:
			continue
		if c.resource_path == Game.selected_car_path or c.model_path == Game.selected_car_path:
			return i
	return 0

# ---------------------------------------------------------------- showroom

func _build_stage() -> void:
	var vc := ViewportContainer.new()
	vc.anchor_right = 1.0
	vc.anchor_bottom = 1.0
	vc.stretch = true
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vc)
	var vp := Viewport.new()
	vp.size = Vector2(1920, 1080)
	vp.render_target_update_mode = Viewport.UPDATE_ALWAYS
	vc.add_child(vp)
	_stage_root = Spatial.new()
	vp.add_child(_stage_root)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#14161A")
	e.ambient_light_color = Color("#14161A")
	e.ambient_light_energy = 0.85
	e.glow_enabled = true
	e.glow_intensity = 0.9
	env.environment = e
	_stage_root.add_child(env)

	var key := DirectionalLight.new()
	key.light_color = Color("#F2F2F2")
	key.light_energy = 1.55
	key.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	_stage_root.add_child(key)

	var rim := OmniLight.new()
	rim.light_color = Color("#E8761A")
	rim.light_energy = 0.65
	rim.omni_range = 10.0
	rim.translation = Vector3(5.2, 2.6, -6.5)
	_stage_root.add_child(rim)

	var rim2 := OmniLight.new()
	rim2.light_color = Color("#1E5AC8")
	rim2.light_energy = 0.28
	rim2.omni_range = 10.0
	rim2.translation = Vector3(-5.2, 2.4, -6.0)
	_stage_root.add_child(rim2)

	var fill := OmniLight.new()
	fill.light_color = Color("#F2F2F2")
	fill.light_energy = 0.75
	fill.omni_range = 14.0
	fill.translation = Vector3(0.0, 2.2, 6.0)
	_stage_root.add_child(fill)

	var spot := SpotLight.new()
	spot.light_color = Color("#F2F2F2")
	spot.light_energy = 3.4
	spot.spot_range = 16.0
	spot.spot_angle = 44.0
	spot.translation = Vector3(0.6, 6.4, 0.0)
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_stage_root.add_child(spot)

	# dark floor with a lit turntable disc
	var floor_mi := MeshInstance.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300.0, 300.0)
	floor_mi.mesh = pm
	var fm := SpatialMaterial.new()
	fm.albedo_color = Color("#14161A")
	fm.roughness = 0.35
	fm.metallic = 0.2
	floor_mi.material_override = fm
	_stage_root.add_child(floor_mi)

	var disc := MeshInstance.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 4.4
	cm.bottom_radius = 4.4
	cm.height = 0.12
	cm.radial_segments = 48
	disc.mesh = cm
	var dm := SpatialMaterial.new()
	dm.albedo_color = Color("#14161A")
	dm.metallic = 0.5
	dm.roughness = 0.34
	dm.emission_enabled = true
	dm.emission = Color("#14161A")
	dm.emission_energy = 0.12
	disc.material_override = dm
	disc.translation = Vector3(0.0, 0.06, 0.0)
	_stage_root.add_child(disc)

	var wall := MeshInstance.new()
	var wb := CubeMesh.new()
	wb.size = Vector3(60.0, 16.0, 0.5)
	wall.mesh = wb
	var wm := SpatialMaterial.new()
	wm.albedo_color = Color("#14161A")
	wm.roughness = 0.9
	wall.material_override = wm
	wall.translation = Vector3(0.0, 8.0, -12.0)
	_stage_root.add_child(wall)

	_pivot = Spatial.new()
	_pivot.translation = Vector3(0.0, 0.13, 0.0)
	_stage_root.add_child(_pivot)

	_cam = Camera.new()
	_cam.translation = Vector3(-1.25, 1.45, 7.35)
	_cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	_cam.fov = 40.0
	_cam.current = true
	_stage_root.add_child(_cam)

# ---------------------------------------------------------------- overlay

func _build_ui() -> void:
	var head := Label.new()
	S.float_label(head, 74, S.TEXT)
	head.text = "GARAGE"
	head.rect_position = Vector2(76, 48)
	add_child(head)

	var sub := Label.new()
	S.float_label(sub, 22, S.MUTED, false)
	sub.text = "%d CARS" % cars.size()
	sub.rect_position = Vector2(80, 128)
	add_child(sub)

	_credits_l = Label.new()
	S.float_label(_credits_l, 30, S.ORANGE)
	_credits_l.align = Label.ALIGN_RIGHT
	_credits_l.rect_position = Vector2(1400, 54)
	_credits_l.rect_size = Vector2(440, 40)
	add_child(_credits_l)

	_bp_l = Label.new()
	S.float_label(_bp_l, 20, S.CYAN, false)
	_bp_l.align = Label.ALIGN_RIGHT
	_bp_l.rect_position = Vector2(1400, 96)
	_bp_l.rect_size = Vector2(440, 30)
	add_child(_bp_l)

	# left column: name, maker, class, rank
	_name_l = Label.new()
	S.float_label(_name_l, 64, S.TEXT)
	_name_l.rect_position = Vector2(76, 640)
	_name_l.rect_size = Vector2(900, 80)
	add_child(_name_l)

	_maker_l = Label.new()
	S.float_label(_maker_l, 26, S.CYAN, false)
	_maker_l.rect_position = Vector2(80, 720)
	add_child(_maker_l)

	_class_l = Label.new()
	S.float_label(_class_l, 26, S.ORANGE)
	_class_l.rect_position = Vector2(80, 760)
	add_child(_class_l)

	_rank_caption = Label.new()
	S.float_label(_rank_caption, 18, S.MUTED, false)
	_rank_caption.text = "RANK"
	_rank_caption.rect_position = Vector2(420, 726)
	add_child(_rank_caption)

	_rank_l = Label.new()
	S.float_label(_rank_l, 54, S.ORANGE)
	_rank_l.rect_position = Vector2(416, 746)
	add_child(_rank_l)

	_state_l = Label.new()
	S.float_label(_state_l, 24, S.GREEN)
	_state_l.rect_position = Vector2(80, 810)
	add_child(_state_l)

	# right column: floating bars
	for i in range(4):
		var b := _Bar.new()
		b.rect_position = Vector2(1180, 548 + i * 76)
		b.rect_size = Vector2(680, 58)
		b.accent = [S.CYAN, S.ORANGE, S.GREEN, S.RED][i]
		add_child(b)
		_bars.append(b)

	# car dots along the bottom
	_dots = Control.new()
	_dots.rect_position = Vector2(0, 1000)
	_dots.rect_size = Vector2(1920, 40)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	_dots.connect("draw", self, "_draw_dots")

	var prev := Act.new()
	add_child(prev)
	prev.setup("  <  PREV", "outline")
	prev.rect_position = Vector2(76, 900)
	prev.connect("pressed", self, "_step", [-1])

	var next := Act.new()
	add_child(next)
	next.setup("NEXT  >  ", "outline")
	next.rect_position = Vector2(392, 900)
	next.connect("pressed", self, "_step", [1])

	var paint := Act.new()
	add_child(paint)
	paint.setup("CUSTOMIZE", "ghost")
	paint.rect_position = Vector2(1000, 900)
	paint.connect("pressed", self, "_customize")

	var act := Act.new()
	add_child(act)
	act.setup("SELECT", "primary")
	act.rect_position = Vector2(1300, 900)
	act.connect("pressed", self, "_select")

	var back := Act.new()
	add_child(back)
	back.setup("BACK", "ghost")
	back.rect_position = Vector2(1600, 900)
	back.connect("pressed", self, "_back")

func _draw_dots() -> void:
	if not _can_draw:
		return
	var n: int = cars.size()
	if n == 0:
		return
	var gap: float = min(18.0, 1500.0 / float(n))
	var total: float = gap * float(n - 1)
	var x0: float = (1920.0 - total) * 0.5
	for i in range(n):
		var c: Color = S.CYAN if i == idx else Color(1, 1, 1, 0.22)
		_dots.draw_circle(Vector2(x0 + gap * float(i), 18.0), 3.0 if i != idx else 4.5, c)

# ---------------------------------------------------------------- state

func _apply_car() -> void:
	if cars.empty():
		return
	car = cars[idx]
	Game.selected_car_path = car.resource_path
	var model_path: String = car.model_path_hi if car.model_path_hi != "" else car.model_path
	if model_path != _model_for:
		_model_for = model_path
		if _model != null and is_instance_valid(_model):
			_model.queue_free()
			_model = null
		var ps: PackedScene = CarRoster.model_scene(car, true)
		if ps != null:
			_model = ps.instance() as Spatial
			if _model != null:
				_pivot.add_child(_model)
				var cfg: Dictionary = Progression.get_car_customization(car.id)
				_tint_model(_model, Color(str(cfg.get("paint_hex", "#D4AF37"))), int(cfg.get("paint_type", 0)))
				CustomParts.apply(_model, car, cfg)
	if not _can_draw:
		return
	var unlocked: bool = Progression.is_car_unlocked(car.id) or car.blueprints_required <= 0
	_name_l.text = car.display_name.to_upper()
	var maker: String = car.manufacturer.to_upper()
	_maker_l.text = "" if maker.find("REAL") >= 0 else maker
	_class_l.text = "CLASS %s" % car.car_class
	_rank_l.text = "%d" % Progression.get_effective_rank(car)
	if unlocked:
		_state_l.text = "UNLOCKED"
		_state_l.add_color_override("font_color", S.GREEN)
	else:
		_state_l.text = "LOCKED  %d / %d BLUEPRINTS" % [Progression.get_blueprints(car.id), car.blueprints_required]
		_state_l.add_color_override("font_color", S.RED)
	_credits_l.text = "CR  %d" % Progression.get_credits()
	_bp_l.text = "BLUEPRINTS  %d" % Progression.get_blueprints(car.id)
	var stats: Array = [
		["TOP SPEED", car.stat_top_speed],
		["ACCELERATION", car.stat_acceleration],
		["HANDLING", car.stat_handling],
		["NITRO", car.stat_nitro],
	]
	for i in range(_bars.size()):
		_bars[i].label = stats[i][0]
		_bars[i].value = float(stats[i][1])
		_bars[i].update()
	_dots.update()

func _step(dir: int) -> void:
	if cars.empty():
		return
	Audio.play_ui_click()
	idx = wrapi(idx + dir, 0, cars.size())
	_spin = 0.0
	_apply_car()

func _paint() -> void:
	if car == null:
		return
	Audio.play_ui_click()
	var palette: Array = [Color("#D4AF37"), Color("#14161A"), Color("#F2F2F2"), Color("#D42A1E"), Color("#E8761A"), Color("#1E5AC8")]
	var cur: Dictionary = Progression.get_car_customization(car.id)
	var hex: String = Game.slot_paint(Game.edit_slot)
	if hex == "":
		hex = str(cur.get("paint_hex", "#D4AF37"))
	var at: int = 0
	for i in range(palette.size()):
		if palette[i].to_html(false) == hex.replace("#", "").to_lower():
			at = i
	var nextc: Color = palette[(at + 1) % palette.size()]
	cur["paint_hex"] = "#" + nextc.to_html(false)
	Progression.save_car_customization(car.id, cur)
	Game.set_slot_paint(Game.edit_slot, "#" + nextc.to_html(false))
	if _model != null and is_instance_valid(_model):
		_tint_model(_model, nextc, int(cur.get("paint_type", 0)))
	_apply_car()

func _customize() -> void:
	if car == null or not _can_draw:
		return
	Audio.play_ui_click()
	var panel: Control = CustomizePanel.new()
	panel.setup(car.id, car.display_name, Progression.get_car_customization(car.id))
	panel.connect("changed", self, "_on_custom_changed")
	add_child(panel)

func _on_custom_changed(cfg: Dictionary) -> void:
	if _model == null or not is_instance_valid(_model) or car == null:
		return
	_tint_model(_model, Color(str(cfg.get("paint_hex", "#D4AF37"))), int(cfg.get("paint_type", 0)))
	CustomParts.apply(_model, car, cfg)
	_apply_car()

# Same palette paint as the race and the lobby: only body-paint surfaces take the colour,
# so the car in the garage is the car that goes on the grid.
func _tint_model(n: Node, col: Color, paint_type: int = 0) -> void:
	var car_id: String = _model_for.get_file().get_basename()
	var meshes: Array = []
	CarPainter.collect_meshes(n, meshes)
	var metallic: float = 0.20
	var rough: float = 0.34
	if paint_type == 1:
		metallic = 0.0
		rough = 0.85      # matte
	elif paint_type == 2:
		metallic = 0.75
		rough = 0.16      # metallic
	CarPainter.apply(meshes, car_id, col, 1.0, metallic, rough, n)

func _find_mesh(n: Node) -> MeshInstance:
	if n is MeshInstance:
		return n as MeshInstance
	for c in n.get_children():
		var m: MeshInstance = _find_mesh(c)
		if m != null:
			return m
	return null

func _select() -> void:
	if car == null:
		return
	if not (Progression.is_car_unlocked(car.id) or car.blueprints_required <= 0):
		Audio.play_ui_back()
		return
	Audio.play_ui_click()
	Game.set_slot_car(Game.edit_slot, car.resource_path)
	_state_l.text = "SELECTED"
	_state_l.add_color_override("font_color", S.CYAN)

func _back() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _process(delta: float) -> void:
	if _pivot == null:
		return
	_spin += delta
	_pivot.rotate_y(delta * 0.28)
	var breathe: float = sin(_spin * 0.7) * 0.06
	if _cam != null:
		_cam.translation.y = 1.45 + breathe
		_cam.look_at(_pivot.global_transform.origin + Vector3(1.1, 0.62, 0.0), Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("steer_left"):
		_step(-1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("steer_right"):
		_step(1)
	elif event.is_action_pressed("ui_cancel"):
		_back()

# Floating stat bar: skewed fill, big number, no panel.
class _Bar extends Control:
	const S = preload("res://ui/components/ui_style.gd")
	var label: String = ""
	var value: float = 0.0
	var accent: Color = Color("#1E5AC8")
	var _f: DynamicFont
	var _fv: DynamicFont

	func _ready() -> void:
		_f = S.font(22)
		_fv = S.font(34)
		connect("draw", self, "_draw")

	func _draw() -> void:
		if VisualServer.get_video_adapter_name() == "":
			return
		var w: float = rect_size.x
		var h: float = 26.0
		var y: float = rect_size.y - h
		var track: Rect2 = Rect2(0, y, w, h)
		draw_colored_polygon(S.skew_rect(track, 12.0), Color(1, 1, 1, 0.07))
		var fill: float = clamp(value / 100.0, 0.0, 1.0)
		var fr: Rect2 = Rect2(0, y, max(4.0, w * fill), h)
		draw_colored_polygon(S.skew_rect(fr, 12.0), accent)
		draw_string(_f, Vector2(0, 22), label, S.TEXT)
		var txt: String = "%d" % int(round(value))
		var tw: float = _fv.get_string_size(txt).x
		draw_string(_fv, Vector2(w - tw, 26), txt, accent)
