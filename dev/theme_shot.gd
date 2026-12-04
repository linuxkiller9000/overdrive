extends Node
# Static render of a themed track. --scene=res://... --at=<m> --mode=chase|left|right|air --out=path
var _n: int = 0
var _out: String = "/downloads/theme.png"
func _ready() -> void:
	var sc: String = "res://tracks/themed/CoastalReal.tscn"
	var at: float = 300.0
	var mode: String = "chase"
	for a in OS.get_cmdline_args():
		if a.begins_with("--scene="): sc = a.substr(8)
		if a.begins_with("--at="): at = float(a.substr(5))
		if a.begins_with("--mode="): mode = a.substr(7)
		if a.begins_with("--out="): _out = a.substr(6)
	var t = load(sc).instance()
	add_child(t)
	var cv: Curve3D = t.racing_path.curve
	var p: Vector3 = cv.interpolate_baked(at)
	var fw: Vector3 = (cv.interpolate_baked(at + 6.0) - p).normalized()
	var side: Vector3 = fw.cross(Vector3.UP).normalized()
	var cam: Camera = Camera.new()
	cam.far = 3000.0
	cam.fov = 70.0
	add_child(cam)
	if mode == "chase":
		var pos: Vector3 = p - fw * 7.0 + Vector3(0, 2.6, 0)
		cam.look_at_from_position(pos, p + fw * 40.0 + Vector3(0, 0.5, 0), Vector3.UP)
	elif mode == "left" or mode == "right":
		var sg: float = 1.0 if mode == "right" else -1.0
		var pos2: Vector3 = p + Vector3(0, 1.6, 0)
		cam.look_at_from_position(pos2, pos2 + side * sg * 30.0 + fw * 12.0, Vector3.UP)
	else:
		var pos3: Vector3 = p + Vector3(0, 220, 0) - fw * 120.0
		cam.look_at_from_position(pos3, p + fw * 60.0, Vector3.UP)
	cam.current = true
func _process(_d: float) -> void:
	_n += 1
	if _n == 12:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[shot] saved ", _out, " err=", img.save_png(_out))
		get_tree().quit()
