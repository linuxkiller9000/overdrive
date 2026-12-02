extends Spatial
# Dev harness (car pack variant): loads a track scene, puts a chase-style camera at given distances along the centreline and saves PNGs.
# Usage: godot --path . res://tools/track_shots.tscn -- --out=/tmp/ts --ds=40,250,640,800
var _poses: Array = []
var _out: String = "/tmp/ts"
var _k: int = 0
var _frames: int = 0
var _cam: Camera
var _track: Node

func _ready() -> void:
	var ds: Array = [40, 250, 640, 800]
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--ds="):
			ds = []
			for t in a.substr(5).split(","):
				ds.append(float(t))
	Directory.new().make_dir_recursive(_out)
	_track = load("res://tracks/procedural/ProcJarama.tscn").instance()
	add_child(_track)
	var f: File = File.new()
	f.open("res://tracks/jarama/centerline.json", File.READ)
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
		var right: Vector3 = fw.cross(Vector3.UP).normalized()
		var cars: Array = ["res://cars_branded/m3_e46/m3_e46_hi.glb", "res://cars_branded/roma/roma.glb", "res://cars_branded/r34_cwest/r34_cwest.glb", "res://cars_branded/g63_amg/g63_amg.glb", "res://cars_branded/supra_a90_lb/supra_a90_lb.glb", "res://cars_branded/bolide/bolide.glb", "res://cars_branded/mustang_gtd/mustang_gtd.glb", "res://cars_branded/tourbillon/tourbillon.glb"]
		var slots: Array = [[0.0, -3.0], [6.0, 2.5], [12.0, -3.2], [18.0, 2.8], [25.0, -2.5], [31.0, 3.0], [38.0, -3.0], [44.0, 2.0]]
		for k in range(cars.size()):
			var ps: PackedScene = load(cars[k]) as PackedScene
			var c: Spatial = ps.instance()
			var sp: Vector3 = p + fw * float(slots[k][0]) + right * float(slots[k][1])
			sp.y = p.y + (sp.y - p.y) * 0.0
			add_child(c)
			c.global_transform = Transform(Basis(Vector3.UP, atan2(-fw.x, -fw.z)), sp + Vector3(0, 0.05, 0))
		_poses.append([p - fw * 14.0 + right * 5.0 + Vector3(0, 2.2, 0), p + fw * 26.0 + Vector3(0, 0.6, 0)])
	_cam = Camera.new()
	_cam.far = 650.0
	_cam.fov = 70.0
	add_child(_cam)
	_cam.current = true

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
