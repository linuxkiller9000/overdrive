extends Node
# Renders what a driver sees past the road edge: --track=braga|dijon|fuente_alamo --at=<metres along the line> --out=path
var _n: int = 0
var _out: String = "/downloads/edge.png"
var cam: Camera
func _ready() -> void:
	var trk: String = "braga"
	var at: float = 400.0
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="): trk = a.substr(8)
		if a.begins_with("--at="): at = float(a.substr(5))
		if a.begins_with("--out="): _out = a.substr(6)
	var names := {"braga": "Braga", "dijon": "Dijon", "fuente_alamo": "FuenteAlamo"}
	var t = load("res://tracks/%s/%s.tscn" % [trk, names[trk]]).instance()
	add_child(t)
	var cv: Curve3D = t.racing_path.curve
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--pt="):
			var xz: PoolStringArray = arg.substr(5).split(",")
			at = cv.get_closest_offset(Vector3(float(xz[0]), 0.35, float(xz[1])))
			print("[edge] offset ", at)
	var p: Vector3 = cv.interpolate_baked(at)
	var a2: Vector3 = cv.interpolate_baked(at + 4.0)
	var fw: Vector3 = (a2 - p).normalized()
	var side: Vector3 = fw.cross(Vector3.UP).normalized()
	cam = Camera.new()
	cam.far = 900.0
	add_child(cam)
	var pos: Vector3 = p + side * 8.0 + Vector3(0, 1.6, 0)
	cam.look_at_from_position(pos, pos + side * 30.0 + fw * 10.0, Vector3.UP)
	cam.current = true
func _process(_d: float) -> void:
	_n += 1
	if _n == 20:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[edge] saved ", _out, " err=", img.save_png(_out))
		get_tree().quit()
