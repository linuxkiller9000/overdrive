extends Node
# Dev probe: what a circuit costs per frame, from the chase camera, at points along the
# racing line. Draw calls, objects, vertices and texture memory are valid numbers under
# llvmpipe; frame rate is not, so it is not measured here.
var _scene: String = "res://tracks/jarama/Jarama.tscn"
var _label: String = "jarama"
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--scene="):
			_scene = a.substr(8)
		if a.begins_with("--label="):
			_label = a.substr(8)
	var t0: int = OS.get_ticks_msec()
	var t: Node = load(_scene).instance()
	add_child(t)
	for a2 in OS.get_cmdline_args():
		if a2.begins_with("--shadow="):
			Settings.shadow_quality = int(a2.substr(9))
			Settings.apply_shadow_quality(t)
	var cam: Camera = Camera.new()
	cam.far = 900.0
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	var load_ms: int = OS.get_ticks_msec() - t0
	var curve: Curve3D = t.racing_path.curve
	if "--casters" in OS.get_cmdline_args():
		var by: Dictionary = {}
		_walk(t, by)
		for k in by:
			print("[casters] ", k, " verts=", by[k])
	var total: float = curve.get_baked_length()
	var poses: Array = []
	var d: float = 0.0
	while d < total:
		var p: Vector3 = curve.interpolate_baked(d)
		var a: Vector3 = curve.interpolate_baked(fmod(d + 10.0, total))
		poses.append(Transform(Basis(), p + Vector3(0, 3.2, 0)).looking_at(a + Vector3(0, 2.4, 0), Vector3.UP))
		d += 140.0
	var dc_max: int = 0
	var dc_sum: int = 0
	var vx_max: int = 0
	var ob_max: int = 0
	for i in range(poses.size()):
		cam.global_transform = poses[i]
		for f in range(4):
			yield(VisualServer, "frame_post_draw")
		var dc: int = int(VisualServer.get_render_info(VisualServer.INFO_DRAW_CALLS_IN_FRAME))
		var ob: int = int(VisualServer.get_render_info(VisualServer.INFO_OBJECTS_IN_FRAME))
		var vx: int = int(VisualServer.get_render_info(VisualServer.INFO_VERTICES_IN_FRAME))
		dc_sum += dc
		dc_max = max(dc_max, dc)
		ob_max = max(ob_max, ob)
		vx_max = max(vx_max, vx)
	var tex: int = int(VisualServer.get_render_info(VisualServer.INFO_TEXTURE_MEM_USED))
	var vid: int = int(VisualServer.get_render_info(VisualServer.INFO_VIDEO_MEM_USED))
	print("[perf] %s load_ms=%d poses=%d drawcalls avg=%d max=%d objects_max=%d verts_max=%d tex_mb=%.1f vram_mb=%.1f" % [
		_label, load_ms, poses.size(), int(dc_sum / max(1, poses.size())), dc_max, ob_max, vx_max,
		float(tex) / 1048576.0, float(vid) / 1048576.0])
	get_tree().quit()

func _walk(n: Node, by: Dictionary) -> void:
	for c in n.get_children():
		if c is MeshInstance and c.mesh != null and c.cast_shadow != GeometryInstance.SHADOW_CASTING_SETTING_OFF and c.visible:
			var v: int = 0
			for i in range(c.mesh.get_surface_count()):
				v += c.mesh.surface_get_array_len(i)
			var k: String = str(c.get_parent().name) + "/" + str(c.name).rstrip("0123456789@")
			by[k] = int(by.get(k, 0)) + v
		elif c is MultiMeshInstance and c.multimesh != null and c.multimesh.mesh != null and c.cast_shadow != GeometryInstance.SHADOW_CASTING_SETTING_OFF:
			var k2: String = "MM/" + str(c.name)
			by[k2] = int(by.get(k2, 0)) + c.multimesh.instance_count * c.multimesh.mesh.surface_get_array_len(0)
		_walk(c, by)
