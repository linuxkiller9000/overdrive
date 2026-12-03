extends Control
# Lobby style race setup, Blur layout: the players' cars along the bottom in the showroom light,
# each player's score above their car, a photo placeholder (or the gamepad number) between the
# cars, and the car / colour choices remembered between races.
# Keys: LEFT/RIGHT car, UP/DOWN colour, TAB next player, 1-4 player count, ENTER race, ESC back.

const S = preload("res://ui/components/ui_style.gd")
const Roster = preload("res://core/car_roster.gd")
const PAINT_TINT: Shader = preload("res://shaders/car_paint_tint_gles2.shader")
const PALETTE: Array = ["#D4AF37", "#14161A", "#F2F2F2", "#C81E1E", "#F2A33A", "#1E5AC8"]
const PALETTE_NAMES: Array = ["GOLD", "BLACK", "WHITE", "RED", "ORANGE", "BLUE"]

var players: int = 2
var slot: int = 0
var cars: Array = []

var _stage: Spatial = null
var _cam: Camera = null
var _models: Array = []
var _plates: Array = []      # per slot: {car_node, labels...}
var _name_l: Label = null
var _count_l: Label = null
var _pad_l: Label = null
var _hint_l: Label = null
var _ready_ok: bool = false
var _need_plates: bool = false

func _ready() -> void:
	cars = Roster.all()
	# remember how many players were set up last time
	var saved_players: int = int(Save.data.get("player_count", players))
	if saved_players >= 1 and saved_players <= 4:
		players = saved_players
	_build_stage()
	_build_ui()
	_rebuild()
	_ready_ok = true

# ---------------------------------------------------------------- showroom

func _build_stage() -> void:
	var vc: ViewportContainer = ViewportContainer.new()
	vc.anchor_right = 1.0
	vc.anchor_bottom = 1.0
	vc.stretch = true
	vc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vc)
	var vp: Viewport = Viewport.new()
	vp.size = Vector2(1920, 1080)
	vp.render_target_update_mode = Viewport.UPDATE_ALWAYS
	vc.add_child(vp)
	_stage = Spatial.new()
	vp.add_child(_stage)

	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#07090F")
	e.ambient_light_color = Color("#2E4155")
	e.ambient_light_energy = 0.55
	e.glow_enabled = true
	e.glow_intensity = 0.9
	env.environment = e
	_stage.add_child(env)

	var key: DirectionalLight = DirectionalLight.new()
	key.light_color = Color("#B8E8FF")
	key.light_energy = 2.15
	key.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	_stage.add_child(key)

	var rim: OmniLight = OmniLight.new()
	rim.light_color = Color("#F2A33A")
	rim.light_energy = 0.95
	rim.omni_range = 14.0
	rim.translation = Vector3(7.0, 3.0, -6.0)
	_stage.add_child(rim)

	var rim2: OmniLight = OmniLight.new()
	rim2.light_color = Color("#1E5AC8")
	rim2.light_energy = 0.6
	rim2.omni_range = 14.0
	rim2.translation = Vector3(-7.0, 2.6, -6.0)
	_stage.add_child(rim2)

	# fill from the camera side so a black car still reads against the dark backdrop
	var fill: OmniLight = OmniLight.new()
	fill.light_color = Color("#9FB4C8")
	fill.light_energy = 0.55
	fill.omni_range = 26.0
	fill.translation = Vector3(0.0, 3.4, 7.0)
	_stage.add_child(fill)

	var floor_mi: MeshInstance = MeshInstance.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(60.0, 60.0)
	var fmat: SpatialMaterial = SpatialMaterial.new()
	fmat.albedo_color = Color("#0C1119")
	fmat.roughness = 0.85
	pm.material = fmat
	floor_mi.mesh = pm
	floor_mi.translation = Vector3(0.0, -0.02, 0.0)
	_stage.add_child(floor_mi)

	_cam = Camera.new()
	_cam.fov = 34.0
	_cam.keep_aspect = Camera.KEEP_HEIGHT
	_stage.add_child(_cam)
	_cam.current = true

func _place_camera(n: int) -> void:
	var back: float = 11.5 + 2.4 * float(max(1, n - 1))
	_cam.translation = Vector3(0.0, 2.9, back)
	_cam.look_at(Vector3(0.0, 0.75, 0.0), Vector3.UP)

# ---------------------------------------------------------------- 2D layer

func _label(txt: String, size: int, col: Color, italic: bool = true) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.align = Label.ALIGN_CENTER
	S.float_label(l, size, col, italic)
	add_child(l)
	return l

func _build_ui() -> void:
	var title: Label = _label("RACE SETUP", 46, S.TEXT)
	title.align = Label.ALIGN_LEFT
	title.rect_position = Vector2(72, 44)
	title.rect_size = Vector2(700, 60)

	_count_l = _label("2 PLAYERS", 26, S.ORANGE)
	_count_l.align = Label.ALIGN_RIGHT
	_count_l.rect_position = Vector2(1120, 56)
	_count_l.rect_size = Vector2(700, 36)

	_name_l = _label("", 34, S.TEXT)
	_name_l.rect_position = Vector2(72, 104)
	_name_l.rect_size = Vector2(900, 44)

	_pad_l = _label("", 22, S.MUTED, false)
	_pad_l.align = Label.ALIGN_RIGHT
	_pad_l.rect_position = Vector2(1000, 108)
	_pad_l.rect_size = Vector2(820, 34)

	_hint_l = _label("LEFT / RIGHT  CAR    UP / DOWN  COLOUR    TAB  PLAYER    1-4  COUNT    ENTER  RACE    ESC  BACK", 20, S.MUTED, false)
	_hint_l.rect_position = Vector2(72, 1010)
	_hint_l.rect_size = Vector2(1400, 30)
	_hint_l.align = Label.ALIGN_LEFT

	# Two people on one keyboard: each seat has its own action set, so the keys are shown
	# next to the pad rather than hidden in a menu.
	var seats: Label = _label("P1  W A S D / ARROWS     P2  I J K L", 18, S.ORANGE, false)
	seats.rect_position = Vector2(72, 966)
	seats.rect_size = Vector2(1400, 26)
	seats.align = Label.ALIGN_LEFT

# ---------------------------------------------------------------- players

func _car_path(i: int) -> String:
	var p: String = Game.slot_car(i)
	if p == "" or not ResourceLoader.exists(p):
		if cars.size() > 0:
			p = str(cars[i % cars.size()].resource_path)
	return p

func _paint_of(i: int) -> String:
	var h: String = Game.slot_paint(i)
	if h == "":
		h = str(PALETTE[i % PALETTE.size()])
	return h

func _rebuild() -> void:
	for m in _models:
		if is_instance_valid(m):
			m.queue_free()
	_models.clear()
	for p in _plates:
		for l in p:
			if is_instance_valid(l):
				l.queue_free()
	_plates.clear()
	if _stage == null:
		return
	_place_camera(players)
	var spacing: float = 4.9 if players <= 2 else 4.3
	for i in range(players):
		var cd = load(_car_path(i))
		if cd == null:
			continue
		var ps: PackedScene = Roster.model_scene(cd, true)
		if ps == null:
			continue
		var m: Spatial = ps.instance() as Spatial
		if m == null:
			continue
		var x: float = (float(i) - float(players - 1) * 0.5) * spacing
		m.translation = Vector3(x, 0.0, 0.0)
		m.rotation_degrees = Vector3(0.0, 0.0, 0.0)   # models face -Z, the camera sits on +Z
		_stage.add_child(m)
		_models.append(m)
		_paint_model(m, Color(_paint_of(i)))
	_need_plates = true
	_count_l.text = "%d PLAYER%s" % [players, "" if players == 1 else "S"]
	var cur = load(_car_path(slot))
	if cur != null:
		_name_l.text = "P%d  %s" % [slot + 1, str(cur.display_name).to_upper()]
	_name_l.add_color_override("font_color", S.ORANGE if slot == 0 else S.CYAN)
	_pad_l.text = "CAR %d OF %d   ·   COLOUR %s" % [cars.find(cur) + 1, cars.size(), _colour_name(_paint_of(slot))]

func _colour_name(hex: String) -> String:
	var h: String = hex.replace("#", "").to_lower()
	for i in range(PALETTE.size()):
		if str(PALETTE[i]).replace("#", "").to_lower() == h:
			return str(PALETTE_NAMES[i])
	return "CUSTOM"

# The car models bake the body colour into their texture, so the paint is a tint over the
# real texture rather than a flat override: the shape, lights, grille and wheels keep their
# detail and only the body colour changes. Surfaces with no texture (the glass) are left alone.
func _paint_model(n: Node, col: Color) -> void:
	_tint_all(n, col)

func _tint_all(n: Node, col: Color) -> void:
	if n is MeshInstance:
		var mi: MeshInstance = n
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var src = mi.mesh.surface_get_material(0)
			if src is SpatialMaterial and (src as SpatialMaterial).albedo_texture != null:
				# palette paint over the baked texture, shading kept as luminance detail
				var sm: ShaderMaterial = ShaderMaterial.new()
				sm.shader = PAINT_TINT
				sm.set_shader_param("albedo_tex", (src as SpatialMaterial).albedo_texture)
				sm.set_shader_param("base_color", col)
				sm.set_shader_param("lum_mean", ArcadeVehicle.paint_lum_mean((src as SpatialMaterial).albedo_texture))
				mi.material_override = sm
			else:
				var mat: SpatialMaterial = SpatialMaterial.new()   # untextured model: paint is the colour
				mat.albedo_color = col
				mat.metallic = 0.18
				mat.roughness = 0.30
				mi.material_override = mat
	for c in n.get_children():
		_tint_all(c, col)

func _find_mesh(n: Node) -> MeshInstance:
	if n is MeshInstance:
		return n as MeshInstance
	for c in n.get_children():
		var r: MeshInstance = _find_mesh(c)
		if r != null:
			return r
	return null

# Score above the car, and between the cars the photo placeholder with the name under it.
func _make_plate(i: int, model: Spatial, cd, x: float) -> void:
	var base: Vector2 = _cam.unproject_position(Vector3(x, 1.75, 0.0))
	var plate: Array = []
	var score: Label = _label("%d" % Progression.get_fans() if i == 0 else "0", 40, S.TEXT)
	score.rect_position = base + Vector2(-160.0, -250.0)
	score.rect_size = Vector2(320.0, 50.0)
	plate.append(score)
	var tag: Label = _label("SCORE", 18, S.MUTED, false)
	tag.rect_position = base + Vector2(-160.0, -204.0)
	tag.rect_size = Vector2(320.0, 26.0)
	plate.append(tag)
	var ground: Vector2 = _cam.unproject_position(Vector3(x, 0.0, 0.0))
	var who: Label = _label("P%d  %s" % [i + 1, "YOU" if i == 0 else "PLAYER %d" % (i + 1)], 22,
		S.ORANGE if i == slot else S.MUTED, false)
	who.rect_position = ground + Vector2(-200.0, 26.0)
	who.rect_size = Vector2(400.0, 30.0)
	plate.append(who)
	_plates.append(plate)

# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if not _ready_ok or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.scancode
	if k == KEY_LEFT or k == KEY_RIGHT:
		_cycle_car(-1 if k == KEY_LEFT else 1)
	elif k == KEY_UP or k == KEY_DOWN:
		_cycle_colour(-1 if k == KEY_UP else 1)
	elif k == KEY_TAB:
		slot = (slot + 1) % players
		_rebuild()
	elif k == KEY_1 or k == KEY_2 or k == KEY_3 or k == KEY_4:
		players = int(k - KEY_0)
		slot = min(slot, players - 1)
		_rebuild()
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		Game.edit_slot = slot
		SceneLoader.change_scene("res://race/Race.tscn")
	elif k == KEY_ESCAPE:
		Audio.play_ui_back()
		SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _cycle_car(dir: int) -> void:
	if cars.empty():
		return
	Audio.play_ui_click()
	var cur: String = _car_path(slot)
	var at: int = 0
	for i in range(cars.size()):
		if str(cars[i].resource_path) == cur:
			at = i
	at = wrapi(at + dir, 0, cars.size())
	Game.set_slot_car(slot, str(cars[at].resource_path))
	_save()
	_rebuild()

func _cycle_colour(dir: int) -> void:
	Audio.play_ui_click()
	var hex: String = _paint_of(slot).replace("#", "").to_lower()
	var at: int = 0
	for i in range(PALETTE.size()):
		if str(PALETTE[i]).replace("#", "").to_lower() == hex:
			at = i
	Game.set_slot_paint(slot, str(PALETTE[wrapi(at + dir, 0, PALETTE.size())]))
	_save()
	_rebuild()

# Choices survive between races: car, colour and player count go into the save file.
func _save() -> void:
	Save.data["player_slots"] = Game.player_slots
	Save.data["player_count"] = players
	Save.save_game()

func _process(_d: float) -> void:
	if _need_plates:
		_need_plates = false
		_build_plates()
	update()

# Plates wait a frame: unprojecting needs a current camera and a sized viewport.
func _build_plates() -> void:
	for p in _plates:
		for l in p:
			if is_instance_valid(l):
				l.queue_free()
	_plates.clear()
	var spacing: float = 4.9 if players <= 2 else 4.3
	for i in range(players):
		var x: float = (float(i) - float(players - 1) * 0.5) * spacing
		_make_plate(i, null, null, x)
		_make_photo(i, x + spacing * 0.5)

# Photo placeholder between the cars: an empty frame with the player's name under it.
func _make_photo(i: int, x: float) -> void:
	if i >= players - 1:
		return
	var at: Vector2 = _cam.unproject_position(Vector3(x, 1.0, 0.0))
	var panel: Panel = Panel.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.10, 0.9)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.35, 0.42, 0.52, 0.55)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	panel.add_stylebox_override("panel", sb)
	panel.rect_position = at + Vector2(-70.0, -30.0)
	panel.rect_size = Vector2(140.0, 104.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_plates.append([panel])
	var pad: Label = _label("PAD %d" % (i + 1), 16, S.MUTED, false)
	pad.rect_position = at + Vector2(-70.0, 82.0)
	pad.rect_size = Vector2(140.0, 24.0)
	_plates.append([pad])
