extends Node
# Dev probe: compares draw calls / objects / vertices per frame and the rendered image with the chunk
# culler off and on, at positions sampled along the racing line. Not used by the game.

func _ready() -> void:
	var scn: PackedScene = load("res://tracks/jarama/Jarama.tscn")
	var tr = scn.instance()
	add_child(tr)
	var cam: Camera = Camera.new()
	cam.far = 650.0
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	yield(get_tree(), "idle_frame")
	var curve: Curve3D = tr.racing_path.curve
	var total: float = curve.get_baked_length()
	var poses: Array = []
	var d: float = 0.0
	while d < total:
		var p: Vector3 = curve.interpolate_baked(d)
		var a: Vector3 = curve.interpolate_baked(fmod(d + 10.0, total))
		poses.append(Transform(Basis(), p + Vector3(0, 4.0, 0)).looking_at(a + Vector3(0, 3.0, 0), Vector3.UP))
		d += 120.0
	var cul: ChunkCuller = tr.culler
	var out: String = OS.get_environment("PROBE_OUT")
	var res: Dictionary = {}
	for pass_i in range(2):
		cul.set_enabled(pass_i == 1)
		cul.toggles = 0
		var rows: Array = []
		for i in range(poses.size()):
			cam.global_transform = poses[i]
			for f in range(5):
				yield(VisualServer, "frame_post_draw")
			var dc: int = int(VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME))
			var ob: int = int(VisualServer.get_render_info(VisualServer.INFO_OBJECTS_IN_FRAME))
			var vx: int = int(VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
			var img: Image = get_viewport().get_texture().get_data()
			img.flip_y()
			img.save_png("%s/p%d_%02d.png" % [out, pass_i, i])
			rows.append([i, dc, ob, vx, cul.visible_count(), cul.toggles])
		res[pass_i] = rows
	print("PROBE_RESULT ", to_json(res))
	get_tree().quit()
