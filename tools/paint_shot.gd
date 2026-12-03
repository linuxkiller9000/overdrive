extends Spatial
# Renders real Vehicle nodes in two palette paints so the paint path can be looked at.
# Dev harness. This is the same Vehicle the race grid builds, not a lobby preview.
#   godot res://tools/paint_shot.tscn -- --a=aventador --b=e30 --pa=#D4AF37 --pb=#1E5AC8 --out=/downloads/paint.png
var _n: int = 0
var _frames: int = 14
var _out: String = "/downloads/paint.png"
var _a: String = "aventador"
var _b: String = "e30"
var _pa: String = "#D4AF37"
var _pb: String = "#1E5AC8"
var _cars: Array = []

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--frames="): _frames = int(arg.substr(9))
		if arg.begins_with("--out="): _out = arg.substr(6)
		if arg.begins_with("--a="): _a = arg.substr(4)
		if arg.begins_with("--b="): _b = arg.substr(4)
		if arg.begins_with("--pa="): _pa = arg.substr(5)
		if arg.begins_with("--pb="): _pb = arg.substr(5)

	var env: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#07090F")
	e.ambient_light_color = Color("#2E4155")
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)

	var key: DirectionalLight = DirectionalLight.new()
	key.light_color = Color("#B8E8FF")
	key.light_energy = 2.15
	key.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	add_child(key)

	var rim: OmniLight = OmniLight.new()
	rim.light_color = Color("#F2A33A")
	rim.light_energy = 0.95
	rim.omni_range = 14.0
	rim.translation = Vector3(7.0, 3.0, -6.0)
	add_child(rim)

	var fill: OmniLight = OmniLight.new()
	fill.light_color = Color("#9FB4C8")
	fill.light_energy = 0.55
	fill.omni_range = 26.0
	fill.translation = Vector3(0.0, 3.4, 7.0)
	add_child(fill)

	var floor_mi: MeshInstance = MeshInstance.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(60.0, 60.0)
	var fmat: SpatialMaterial = SpatialMaterial.new()
	fmat.albedo_color = Color("#0C1119")
	fmat.roughness = 0.85
	pm.material = fmat
	floor_mi.mesh = pm
	floor_mi.translation = Vector3(0.0, -0.02, 0.0)
	add_child(floor_mi)

	var cam: Camera = Camera.new()
	cam.fov = 34.0
	cam.keep_aspect = Camera.KEEP_HEIGHT
	cam.translation = Vector3(0.0, 2.2, 11.0)
	add_child(cam)
	cam.look_at(Vector3(0.0, 0.7, 0.0), Vector3.UP)
	cam.current = true

	var Roster = load("res://core/car_roster.gd")
	var vs: PackedScene = load("res://vehicle/Vehicle.tscn")
	var pairs: Array = [[_a, _pa, -2.7], [_b, _pb, 2.7]]
	for p in pairs:
		var v = vs.instance()
		var cd = null
		for c in Roster.all():
			if str(c.id) == str(p[0]):
				cd = c
		if cd == null:
			print("[paint_shot] no car ", p[0])
			continue
		v.car_data = cd
		v.is_player = false
		add_child(v)
		v.set_paint_color(Color(str(p[1])))
		v.translation = Vector3(float(p[2]), 0.0, 0.0)
		v.rotation_degrees = Vector3(0.0, 22.0 if float(p[2]) < 0.0 else -22.0, 0.0)
		v.mode = RigidBody.MODE_STATIC
		_cars.append(v)
	print("[paint_shot] ", _a, " ", _pa, " / ", _b, " ", _pb)

func _process(_d: float) -> void:
	_n += 1
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[paint_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
