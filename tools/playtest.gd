extends Node
# Dev harness: captures screenshots and logs scene/fps while a scripted playthrough runs.
# Only active when --shots=<dir> is passed on the command line.

var out_dir: String = ""
var interval: float = 2.0
var elapsed: float = 0.0
var index: int = 0
var no_post: bool = false
var _post_removed: bool = false

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shots="):
			out_dir = arg.split("=")[1]
		elif arg == "--no-post":
			no_post = true
	if out_dir == "":
		set_process(false)
	else:
		var d: Directory = Directory.new()
		d.make_dir_recursive(out_dir)
		print("[Playtest] capturing to ", out_dir)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= interval:
		elapsed = 0.0
		_capture()

func _diag() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var meshes: int = 0
	var stack: Array = [scene]
	while not stack.empty():
		var n = stack.pop_back()
		if n is MeshInstance:
			meshes += 1
		for c in n.get_children():
			stack.append(c)
	var cam: Camera = get_viewport().get_camera()
	var cam_pos: String = "none"
	if cam != null:
		cam_pos = str(cam.global_transform.origin)
	print("[Diag] meshes=%d camera=%s children=%d" % [meshes, cam_pos, scene.get_child_count()])

func _capture() -> void:
	yield(VisualServer, "frame_post_draw")
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	index += 1
	var path: String = out_dir + "/shot_%03d.png" % index
	var err: int = img.save_png(path)
	var scene_path: String = "?"
	if get_tree().current_scene != null:
		scene_path = get_tree().current_scene.filename
	print("[Playtest] %s scene=%s fps=%d err=%d" % [path, scene_path, Engine.get_frames_per_second(), err])
	_diag()
	if no_post and not _post_removed and get_tree().current_scene != null:
		var pp: Node = get_tree().current_scene.get_node_or_null("PostProcess")
		if pp != null:
			pp.queue_free()
			_post_removed = true
			print("[Playtest] post-process disabled")
