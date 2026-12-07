extends Node
# Dev rig (untracked): one flat grey quad facing the camera at a known distance, with the
# scene's fog on or off, so the fog curve can be read as a colour. --dist=100 --fog=1 --out=/tmp/x
var _n: int = 0
var _dist: float = 100.0
var _fog: bool = true
var _out: String = "/tmp/fog_test"
var _shaded: bool = false

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--dist="):
			_dist = float(a.substr(7))
		if a.begins_with("--fog="):
			_fog = a.substr(6) == "1"
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--shaded="):
			_shaded = a.substr(9) == "1"
	var cam: Camera = Camera.new()
	cam.fov = 70.0
	cam.far = 4000.0
	cam.current = true
	add_child(cam)
	var quad: MeshInstance = MeshInstance.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(_dist * 0.25, _dist * 0.25)
	quad.mesh = q
	var m: SpatialMaterial = SpatialMaterial.new()
	m.flags_unshaded = not _shaded
	m.albedo_color = Color(0.5, 0.5, 0.5, 1.0)
	quad.material_override = m
	quad.translation = Vector3(0.0, 0.0, -_dist)
	add_child(quad)
	if _shaded:
		var dl: DirectionalLight = DirectionalLight.new()
		dl.transform = Transform(Basis(), Vector3(0.0, 50.0, 50.0))
		add_child(dl)
	var we: WorldEnvironment = WorldEnvironment.new()
	var e: Environment = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.0, 0.0, 0.0, 1.0)
	e.fog_enabled = _fog
	e.fog_color = Color(1.0, 0.0, 1.0, 1.0)
	e.fog_depth_begin = 160.0
	e.fog_depth_end = 1300.0
	we.environment = e
	add_child(we)
	print("[FogTest] dist=", _dist, " fog=", _fog, " begin=160 end=1300 color=magenta quad=0.5 grey")
	print("[FogTest] env: fog_enabled=", e.fog_enabled, " depth_enabled=", e.fog_depth_enabled, " height_enabled=", e.fog_height_enabled, " depth_begin=", e.fog_depth_begin, " depth_end=", e.fog_depth_end, " height_min=", e.fog_height_min, " height_max=", e.fog_height_max)

func _process(_d: float) -> void:
	_n += 1
	if _n == 6:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + ".png")
		print("[FogTest] saved ", _out)
		get_tree().quit()
