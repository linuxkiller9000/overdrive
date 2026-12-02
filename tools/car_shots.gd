extends Spatial
# Dev harness: front 3/4 shot of every glb under cars_*/ . godot ... res://tools/car_shots.tscn -- --out=/tmp/cs
var _list: Array = []
var _k: int = 0
var _frames: int = 0
var _out: String = "/tmp/cs"
var _cam: Camera
var _cur: Spatial = null

func _scan(dir: String) -> void:
	var d: Directory = Directory.new()
	if d.open(dir) != OK:
		return
	d.list_dir_begin(true, true)
	var n: String = d.get_next()
	while n != "":
		if d.current_is_dir():
			_scan(dir + "/" + n)
		elif n.ends_with(".glb") and not n.ends_with("_hi.glb"):
			_list.append(dir + "/" + n)
		n = d.get_next()

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	Directory.new().make_dir_recursive(_out)
	_scan("res://cars_branded")
	_scan("res://cars_generic")
	_list.sort()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.7, 0.9)
	env.ambient_light_color = Color(0.7, 0.75, 0.85)
	env.ambient_light_energy = 0.8
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight = DirectionalLight.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	add_child(sun)
	var g: MeshInstance = MeshInstance.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(60, 60)
	g.mesh = pm
	var gm: SpatialMaterial = SpatialMaterial.new()
	gm.albedo_color = Color(0.25, 0.25, 0.27)
	g.material_override = gm
	add_child(g)
	_cam = Camera.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.current = true
	_cam.look_at_from_position(Vector3(-4.5, 1.8, -7.0), Vector3(0, 0.7, 0), Vector3.UP)

func _process(_dt: float) -> void:
	_frames += 1
	if _frames % 5 == 1:
		if _cur != null:
			_cur.queue_free()
			_cur = null
		if _k >= _list.size():
			get_tree().quit()
			return
		var ps: PackedScene = load(_list[_k]) as PackedScene
		if ps != null:
			_cur = ps.instance()
			add_child(_cur)
	if _frames % 5 == 4 and _cur != null:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + "/" + _list[_k].get_file().get_basename() + ".png")
		_k += 1
