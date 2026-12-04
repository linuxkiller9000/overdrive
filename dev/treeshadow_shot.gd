extends Node
# Dev: frames grass beside the road from a low roadside camera, to judge forest shadows.
#   --scene=res://tracks/braga/Braga.tscn --cast=0|1 --d=600 --out=/tmp/ts
func _ready() -> void:
	var scene: String = "res://tracks/braga/Braga.tscn"
	var cast: bool = true
	var dist: float = 600.0
	var out: String = "/tmp/ts"
	var sun: Vector2 = Vector2(999, 0)
	for a in OS.get_cmdline_args():
		if a.begins_with("--scene="): scene = a.substr(8)
		if a.begins_with("--cast="): cast = a.substr(7) == "1"
		if a.begins_with("--d="): dist = float(a.substr(4))
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--sun="):
			var pr: PoolStringArray = a.substr(6).split(",")
			sun = Vector2(float(pr[0]), float(pr[1]))
	var t: Node = load(scene).instance()
	add_child(t)
	var cam: Camera = Camera.new()
	cam.far = 600.0
	cam.fov = 65.0
	add_child(cam)
	cam.current = true
	for i in range(90): yield(get_tree(), "idle_frame")
	if sun.x != 999:
		var dl: DirectionalLight = t.get_node_or_null("DirectionalLight") as DirectionalLight
		if dl != null:
			dl.rotation_degrees = Vector3(sun.x, sun.y, 0)
	var nforest: int = 0
	for c in t.get_children():
		if c is MeshInstance and "RoadsideTrees" in str(c.name):
			nforest += 1
			c.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance.SHADOW_CASTING_SETTING_OFF
	print("[treeshadow] forest cells ", nforest, " cast=", cast)
	var curve: Curve3D = t.racing_path.curve
	var p: Vector3 = curve.interpolate_baked(dist)
	var a: Vector3 = curve.interpolate_baked(dist + 12.0)
	var fwd: Vector3 = (a - p); fwd.y = 0; fwd = fwd.normalized()
	var right: Vector3 = Vector3(-fwd.z, 0, fwd.x)
	var k: int = 0
	for side in [1.0, -1.0]:
		var pos: Vector3 = p + Vector3(0, 3.2, 0)
		var tgt: Vector3 = p + right * side * 24.0 + fwd * 14.0 + Vector3(0, -1.0, 0)
		cam.global_transform = Transform(Basis(), pos).looking_at(tgt, Vector3.UP)
		for f in range(6): yield(VisualServer, "frame_post_draw")
		var im: Image = get_viewport().get_texture().get_data()
		im.flip_y()
		im.save_png("%s_%d.png" % [out, k])
		k += 1
	get_tree().quit()
