extends Spatial
# Dev tool: renders the whole roster (or a subset) in one palette colour, a grid of cars
# per frame, to check which surfaces the paint map catches. Run:
#   godot --path . tools/paint_sheet.tscn -- --paint=#D4AF37 --out=/downloads/sheet --cars=all

const Roster = preload("res://core/car_roster.gd")
const CarPainter = preload("res://vehicle/car_painter.gd")

var _cars: Array = []
var _paint := Color("#D4AF37")
var _out := "/downloads/paint_sheet"
var _per := 8
var _batch := 0
var _waiting := -1
var _stage: Spatial

func _ready() -> void:
	var only := {}
	for a in OS.get_cmdline_args():
		if a.begins_with("--paint="):
			_paint = Color(a.split("=")[1])
		elif a.begins_with("--out="):
			_out = a.split("=")[1]
		elif a.begins_with("--per="):
			_per = int(a.split("=")[1])
		elif a.begins_with("--cars="):
			var spec: String = a.split("=")[1]
			if spec != "all":
				for id in spec.split(","):
					only[id] = true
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
	var cam := Camera.new()
	add_child(cam)
	cam.translation = Vector3(0, 2.9, 13.0)
	cam.look_at(Vector3(0, 0.5, -3.0), Vector3.UP)
	cam.current = true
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
		if cd == null:
			continue
		var id: String = p.get_file().get_basename()
		if not only.empty() and not (only.has(id) or only.has(id.trim_suffix("_hi"))):
			continue
		_cars.append(cd)
	print("[paint_sheet] cars: ", _cars.size(), " paint: #", _paint.to_html(false))
	_next_batch()

func _next_batch() -> void:
	for c in _stage.get_children():
		c.queue_free()
	if _batch * _per >= _cars.size():
		print("[paint_sheet] done")
		get_tree().quit()
		return
	var layout := []
	for i in range(_per):
		var gi: int = _batch * _per + i
		if gi >= _cars.size():
			break
		var cd: CarData = _cars[gi]
		var ps: PackedScene = Roster.model_scene(cd, true)
		if ps == null:
			continue
		var m: Spatial = ps.instance() as Spatial
		if m == null:
			continue
		var sc: float = float(cd.model_scale) if cd.model_scale > 0.0 else 1.0
		m.scale = Vector3(sc, sc, sc)
		var cols: int = 4 if _per > 6 else 3
		var col: int = i % cols
		var row: int = i / cols
		m.translation = Vector3((float(col) - float(cols - 1) * 0.5) * 5.5, 0.0, 1.5 - row * 8.5)
		m.rotation_degrees = Vector3(0, -32, 0)
		_stage.add_child(m)
		# sit the model on its wheels: GLB origins vary (some at car centre)
		var aabb: AABB = _model_aabb(m)
		if aabb.size.y > 0.01:
			m.translation.y = -aabb.position.y
		var meshes: Array = []
		CarPainter.collect_meshes(m, meshes)
		var mp: String = cd.model_path_hi if cd.model_path_hi != "" else cd.model_path
		var id: String = mp.get_file().get_basename()
		var mats: Array = CarPainter.apply(meshes, id, _paint, 1.0, 0.20, 0.34, m)
		layout.append("%s(%d)" % [id, mats.size()])
	print("[paint_sheet] batch ", _batch, ": ", layout)
	_waiting = 5

func _model_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack := [n]
	while not stack.empty():
		var c: Node = stack.pop_back()
		if c is MeshInstance and (c as MeshInstance).mesh != null:
			var a: AABB = (c as MeshInstance).get_aabb()
			a = (n as Spatial).global_transform.affine_inverse().xform((c as MeshInstance).global_transform.xform(a))
			if first:
				out = a
				first = false
			else:
				out = out.merge(a)
		for k in c.get_children():
			stack.push_back(k)
	return out

func _process(_d: float) -> void:
	if _waiting < 0:
		return
	_waiting -= 1
	if _waiting == 0:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		var path: String = "%s_%d.png" % [_out, _batch]
		print("[paint_sheet] wrote ", path, " err=", img.save_png(path))
		_batch += 1
		_next_batch()
