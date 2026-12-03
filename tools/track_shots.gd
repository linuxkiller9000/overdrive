extends Spatial
# Dev harness: loads a track scene, puts a chase-style camera at given distances along the centreline and saves PNGs.
# Usage: godot --path . res://tools/track_shots.tscn -- --out=/tmp/ts --ds=40,250,640,800
var _poses: Array = []
var _out: String = "/tmp/ts"
var _scene_path: String = "res://tracks/procedural/ProcJarama.tscn"
var _cl_path: String = "res://tracks/jarama/centerline.json"
var _flat: bool = false
var _tint: bool = false
var _bg_on: bool = false
var _matid: bool = false
var _legend: Dictionary = {}
var _bg: Color = Color(1, 0, 1)
var _k: int = 0
var _frames: int = 0
var _cam: Camera
var _track: Node

func _paint_env(n: Node) -> void:
	if n is WorldEnvironment and n.environment != null:
		n.environment.background_mode = Environment.BG_COLOR
		n.environment.background_color = _bg
		n.environment.background_sky = null
		n.environment.fog_enabled = false
	for c in n.get_children():
		_paint_env(c)

func _ready() -> void:
	var ds: Array = [40, 250, 640, 800]
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--ds="):
			ds = []
			for t in a.substr(5).split(","):
				ds.append(float(t))
		if a.begins_with("--scene="):
			_scene_path = a.substr(8)
		if a.begins_with("--cl="):
			_cl_path = a.substr(5)
		if a == "--flat":
			_flat = true
		if a == "--tint":
			_tint = true
		if a == "--matid":
			_matid = true
		if a.begins_with("--bg="):
			_bg_on = true
			var nm: String = a.substr(5)
			if nm == "magenta":
				_bg = Color(1, 0, 1)
			elif nm == "green":
				_bg = Color(0, 1, 0)
	Directory.new().make_dir_recursive(_out)
	_track = load(_scene_path).instance()
	add_child(_track)
	if _flat:
		_unshade(_track)
	if _tint:
		_tint_by_class(_track)
	if _matid:
		_matid_pass(_track)
		var lf: File = File.new()
		lf.open(_out + "/legend.json", File.WRITE)
		lf.store_string(JSON.print(_legend))
		lf.close()
	if _bg_on:
		# diagnostic: paint the sky and the clear colour so a hole in the terrain shows up
		VisualServer.set_default_clear_color(_bg)
		_paint_env(_track)
	var f: File = File.new()
	f.open(_cl_path, File.READ)
	var pts: Array = parse_json(f.get_as_text())["points"]
	f.close()
	var acc: float = 0.0
	var dist: Array = [0.0]
	for i in range(1, pts.size()):
		acc += Vector3(pts[i][0], pts[i][1], pts[i][2]).distance_to(Vector3(pts[i - 1][0], pts[i - 1][1], pts[i - 1][2]))
		dist.append(acc)
	for d in ds:
		var i: int = 0
		for j in range(pts.size()):
			if dist[j] <= d:
				i = j
		var p: Vector3 = Vector3(pts[i][0], pts[i][1], pts[i][2])
		var pa: Vector3 = Vector3(pts[i - 3][0], pts[i - 3][1], pts[i - 3][2])
		var pb: Vector3 = Vector3(pts[min(pts.size() - 1, i + 7)][0], pts[min(pts.size() - 1, i + 7)][1], pts[min(pts.size() - 1, i + 7)][2])
		var fw: Vector3 = (p - pa)
		fw.y = 0.0
		fw = fw.normalized()
		_poses.append([p - fw * 9.0 + Vector3(0, 3.4, 0), pb + Vector3(0, 1.0, 0)])
	_cam = Camera.new()
	_cam.far = 700.0
	_cam.fov = 70.0
	add_child(_cam)
	_cam.current = true

func _unshade(n: Node) -> void:
	if n is MeshInstance:
		var mi: MeshInstance = n as MeshInstance
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var m = mi.get_surface_material(i)
				if m is SpatialMaterial:
					var u: SpatialMaterial = m.duplicate()
					u.flags_unshaded = true
					mi.set_surface_material(i, u)
	for c in n.get_children():
		_unshade(c)

# Diagnostic: one exact unshaded colour per surface name, plus a legend file, so a
# pixel in the render maps back to a named material with no ambiguity.
func _id_color(idx: int) -> Color:
	return Color(float(20 + (idx % 6) * 40) / 255.0, float(20 + (int(idx / 6) % 6) * 40) / 255.0, float(20 + (int(idx / 36) % 6) * 40) / 255.0)

func _matid_collect(n: Node, names: Array) -> void:
	if n is MeshInstance and n.mesh != null:
		for i in range(n.mesh.get_surface_count()):
			var nm: String = n.mesh.surface_get_name(i)
			if nm == "":
				nm = "surface_%d" % i
			if not names.has(nm):
				names.append(nm)
	for c in n.get_children():
		_matid_collect(c, names)

func _matid_pass(n: Node) -> void:
	var names: Array = []
	_matid_collect(n, names)
	names.sort()
	for i in range(names.size()):
		var c: Color = _id_color(i)
		_legend[names[i]] = [int(round(c.r * 255.0)), int(round(c.g * 255.0)), int(round(c.b * 255.0))]
	_matid_apply(n)
	_paint_env(n)

func _matid_apply(n: Node) -> void:
	if n is MeshInstance and n.mesh != null:
		for i in range(n.mesh.get_surface_count()):
			var nm: String = n.mesh.surface_get_name(i)
			if nm == "":
				nm = "surface_%d" % i
			var m: SpatialMaterial = SpatialMaterial.new()
			m.flags_unshaded = true
			m.params_cull_mode = SpatialMaterial.CULL_DISABLED
			var e: Array = _legend[nm]
			m.albedo_color = Color(float(e[0]) / 255.0, float(e[1]) / 255.0, float(e[2]) / 255.0)
			n.set_surface_material(i, m)
	for c in n.get_children():
		_matid_apply(c)

func _tint_by_class(n: Node) -> void:
	if n is MeshInstance:
		var mi: MeshInstance = n as MeshInstance
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var nm: String = mi.mesh.surface_get_name(i)
				var m: SpatialMaterial = SpatialMaterial.new()
				m.flags_unshaded = true
				if nm.begins_with("atlas_o0"):
					m.albedo_color = Color(1, 0, 1)
				elif nm.begins_with("atlas_o1"):
					m.albedo_color = Color(0, 1, 0)
				elif nm.begins_with("atlas_a0"):
					m.albedo_color = Color(0, 0.3, 1)
				elif nm.begins_with("color"):
					m.albedo_color = Color(1, 1, 0)
				else:
					m.albedo_color = Color(0.25, 0.25, 0.25)
				mi.set_surface_material(i, m)
	for c in n.get_children():
		_tint_by_class(c)

func _process(_dt: float) -> void:
	_frames += 1
	if _k >= _poses.size():
		get_tree().quit()
		return
	if _frames == 1:
		_cam.look_at_from_position(_poses[_k][0], _poses[_k][1], Vector3.UP)
	if _frames == 4:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + "/pose_%02d.png" % _k)
		print("[Shots] saved pose ", _k)
		_k += 1
		_frames = 0
