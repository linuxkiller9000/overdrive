extends Spatial
# Dev tool: per-car paint audit. Renders every roster car alone, unpainted then gold,
# side + rear three-quarter, and measures (a) gold pixels inside each wheel mesh's
# projected rect (paint leaking onto wheels) and (b) body luma spread (flat look).
# Run:
#   godot --path . tools/paint_audit.tscn -- --paint=#D4AF37 --out=/downloads/audit

const Roster = preload("res://core/car_roster.gd")
const CarPainter = preload("res://vehicle/car_painter.gd")

var _cars: Array = []
var _paint := Color("#D4AF37")
var _out := "/downloads/audit"
var _idx := -1
var _phase := 0  # 0 unpainted side, 1 painted side, 2 painted 3q
var _waiting := -1
var _cam: Camera
var _stage: Spatial
var _model: Spatial
var _car_aabb := AABB()
var _wheel_rects: Array = []  # of Rect2 in screen space
var _car_rect := Rect2()
var _report := {}
var _gold_unpainted := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--paint="):
			_paint = Color(a.split("=")[1])
		elif a.begins_with("--out="):
			_out = a.split("=")[1]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var sun := DirectionalLight.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.35
	add_child(sun)
	_cam = Camera.new()
	add_child(_cam)
	_cam.current = true
	var ground := MeshInstance.new()
	var gm := CubeMesh.new()
	gm.size = Vector3(60, 0.1, 40)
	ground.mesh = gm
	ground.translation = Vector3(0, -0.06, -4)
	var gmat := SpatialMaterial.new()
	gmat.albedo_color = Color(0.16, 0.16, 0.18)
	ground.material_override = gmat
	add_child(ground)
	_stage = Spatial.new()
	add_child(_stage)
	for p in Roster.paths():
		var cd: CarData = load(p) as CarData
		if cd != null:
			_cars.append(cd)
	print("[paint_audit] cars: ", _cars.size())
	_next_car()

func _next_car() -> void:
	if _model != null:
		_model.queue_free()
		_model = null
	_idx += 1
	if _idx >= _cars.size():
		_finish()
		return
	_phase = 0
	_spawn(false)

func _spawn(painted: bool) -> void:
	if _model != null:
		_model.queue_free()
	var cd: CarData = _cars[_idx]
	var ps: PackedScene = Roster.model_scene(cd, true)
	if ps == null:
		_next_car()
		return
	var m: Spatial = ps.instance() as Spatial
	m.rotation_degrees = Vector3(0, 90, 0)  # side to a +z camera
	_stage.add_child(m)
	_model = m
	_car_aabb = _model_aabb(m)
	if _car_aabb.size.y > 0.01:
		m.translation.y = -_car_aabb.position.y
		_car_aabb.position.y = 0.0
	# frame the car
	var c: Vector3 = _car_aabb.position + _car_aabb.size * 0.5
	var rad: float = max(_car_aabb.size.x, _car_aabb.size.z) * 0.5
	var dist: float = rad / tan(deg2rad(_cam.fov * 0.5)) * 1.25 + rad * 0.3
	if _phase == 2:
		_cam.translation = Vector3(dist * 0.55, _car_aabb.size.y * 0.75 + 0.4, -dist * 0.85)
	else:
		_cam.translation = Vector3(0, _car_aabb.size.y * 0.45 + 0.3, dist)
	_cam.look_at(c, Vector3.UP)
	# wheel meshes: geometric heuristic in model space
	_wheel_rects.clear()
	if not painted:
		_find_wheels(m)
	else:
		var meshes: Array = []
		CarPainter.collect_meshes(m, meshes)
		var mp: String = cd.model_path_hi if cd.model_path_hi != "" else cd.model_path
		var id: String = mp.get_file().get_basename()
		var mats: Array = CarPainter.apply(meshes, id, _paint, 1.0, 0.20, 0.34, m)
		_report["mats"] = mats.size()
	_waiting = 3

func _find_wheels(m: Spatial) -> void:
	var painted_ids := {}
	var meshes: Array = []
	CarPainter.collect_meshes(m, meshes)
	# which meshes WOULD be painted
	var cd: CarData = _cars[_idx]
	var mp: String = cd.model_path_hi if cd.model_path_hi != "" else cd.model_path
	var id: String = mp.get_file().get_basename()
	var cmap: Dictionary = CarPainter.MAP.by_car(id)
	# instance counts per mesh resource (shared mesh used 2-4x low down = wheels)
	var use_count := {}
	for mi in meshes:
		use_count[mi.mesh] = int(use_count.get(mi.mesh, 0)) + 1
	var wheel_names := {}
	var h: float = max(_car_aabb.size.y, 0.01)
	var len_: float = max(_car_aabb.size.x, max(_car_aabb.size.z, 0.01))
	for mi in meshes:
		var a: AABB = _mesh_aabb_in_car(m, mi)
		var cy: float = (a.position.y + a.size.y * 0.5) / h
		var ex: float = a.size.x
		var ez: float = a.size.z
		var ey: float = a.size.y
		var is_wheel := false
		if cy < 0.5 and max(ex, ez) < 0.38 * len_ and ey < 0.75 * h and ey > 0.12 * h:
			var mn: float = min(ex, ez)
			var mx: float = max(ex, ez)
			if mn / max(mx, 0.001) > 0.30 and ey / mx > 0.45:
				is_wheel = true
		if cy < 0.5 and int(use_count[mi.mesh]) >= 2 and max(ex, ez) < 0.5 * len_ and ey < 0.8 * h:
			is_wheel = true
		if is_wheel:
			wheel_names[mi.name] = true
			_project_rect(a)
	# painted?
	var painted_wheels := []
	for mi in meshes:
		if not wheel_names.has(mi.name):
			continue
		if cmap.has(mi.name) or cmap.empty():
			if cmap.has(mi.name):
				painted_wheels.append(mi.name)
			else:
				var src: Material = mi.mesh.surface_get_material(0)
				if CarPainter._legacy_entry(mi, src) != null:
					painted_wheels.append(mi.name)
	_report["wheels"] = wheel_names.keys()
	_report["painted_wheels"] = painted_wheels

func _project_rect(a: AABB) -> void:
	var r := Rect2()
	var first := true
	for i in range(8):
		var p := Vector3(a.position.x if i & 1 == 0 else a.end.x, a.position.y if i & 2 == 0 else a.end.y, a.position.z if i & 4 == 0 else a.end.z)
		var sp: Vector2 = _cam.unproject_position(_stage.to_global(p))
		if first:
			r = Rect2(sp, Vector2.ZERO)
			first = false
		else:
			r = r.expand(sp)
	r = r.grow(-r.size.x * 0.12)
	_wheel_rects.append(r)

func _model_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack := [n]
	while not stack.empty():
		var c: Node = stack.pop_back()
		if c is MeshInstance and (c as MeshInstance).mesh != null:
			var a: AABB = _mesh_aabb_in_car(n, c)
			if first:
				out = a
				first = false
			else:
				out = out.merge(a)
		for k in c.get_children():
			stack.push_back(k)
	return out

func _mesh_aabb_in_car(root: Node, mi: MeshInstance) -> AABB:
	var a: AABB = mi.get_aabb()
	return (root as Spatial).global_transform.affine_inverse().xform(mi.global_transform.xform(a))

func _process(_d: float) -> void:
	if _waiting < 0:
		return
	_waiting -= 1
	if _waiting > 0:
		return
	_waiting = -1
	var cd: CarData = _cars[_idx]
	var mp: String = cd.model_path_hi if cd.model_path_hi != "" else cd.model_path
	var id: String = mp.get_file().get_basename()
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	if _phase == 0:
		_gold_unpainted = _gold_frac(img)
		_phase = 1
		_spawn(true)
		return
	elif _phase == 1:
		var gf: float = _gold_frac(img)
		_report["gold_delta"] = stepify(gf - _gold_unpainted, 0.001)
		_report["body_std"] = stepify(_body_std(img), 0.001)
		img.save_png("%s_%s_side.png" % [_out, id])
		_phase = 2
		_spawn(true)
		return
	else:
		img.save_png("%s_%s_34.png" % [_out, id])
		print("AUDIT|", id, "|mats=", _report.get("mats", 0), "|wheels=", _report.get("wheels", []), "|painted_wheels=", _report.get("painted_wheels", []), "|gold_delta=", _report.get("gold_delta", 0), "|body_std=", _report.get("body_std", 0))
		_report = {}
		_next_car()

# fraction of gold-hue pixels inside the wheel rects (0 if no wheels found)
func _gold_frac(img: Image) -> float:
	if _wheel_rects.empty():
		return 0.0
	img.lock()
	var tot := 0
	var gold := 0
	for r in _wheel_rects:
		var rr: Rect2 = r.clip(Rect2(0, 0, img.get_width(), img.get_height()))
		for y in range(int(rr.position.y), int(rr.end.y), 2):
			for x in range(int(rr.position.x), int(rr.end.x), 2):
				var c: Color = img.get_pixel(x, y)
				tot += 1
				if c.r > 0.45 and c.g > 0.35 and c.b < 0.38 and c.r > c.b + 0.25:
					gold += 1
	img.unlock()
	return float(gold) / max(tot, 1)

# luma stddev over the body band (middle of the car's screen bbox, above the wheels)
func _body_std(img: Image) -> float:
	var r := Rect2()
	var first := true
	for i in range(8):
		var p := Vector3(_car_aabb.position.x if i & 1 == 0 else _car_aabb.end.x, _car_aabb.position.y if i & 2 == 0 else _car_aabb.end.y, _car_aabb.position.z if i & 4 == 0 else _car_aabb.end.z)
		var sp: Vector2 = _cam.unproject_position(_stage.to_global(p))
		if first:
			r = Rect2(sp, Vector2.ZERO)
			first = false
		else:
			r = r.expand(sp)
	r = r.clip(Rect2(0, 0, img.get_width(), img.get_height()))
	var y0: float = r.position.y + r.size.y * 0.12
	var y1: float = r.position.y + r.size.y * 0.62
	img.lock()
	var n := 0
	var sum := 0.0
	var sum2 := 0.0
	for y in range(int(y0), int(y1), 2):
		for x in range(int(r.position.x), int(r.end.x), 2):
			var c: Color = img.get_pixel(x, y)
			# skip background and ground
			if abs(c.r - 0.10) < 0.06 and abs(c.b - 0.12) < 0.06:
				continue
			if abs(c.r - 0.16) < 0.05 and abs(c.b - 0.18) < 0.05:
				continue
			var l: float = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			n += 1
			sum += l
			sum2 += l * l
	img.unlock()
	if n < 100:
		return -1.0
	var mean: float = sum / n
	return sqrt(max(sum2 / n - mean * mean, 0.0))

func _finish() -> void:
	print("[paint_audit] done")
	get_tree().quit()
