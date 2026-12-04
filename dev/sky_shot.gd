extends Spatial
# Dev rig: look up at the sky dome of one circuit, so the cloud deck and gradient are
# actually judged instead of glimpsed over a horizon.
var _n: int = 0
var _scene: String = "res://tracks/spa/Spa.tscn"
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--scene="):
			_scene = a.substr(8)
	Game.selected_track_path = "res://data/tracks/spa_francorchamps.tres"
	var t: Node = load(_scene).instance()
	add_child(t)
	var cam: Camera = Camera.new()
	cam.fov = 70.0
	cam.far = 4000.0
	add_child(cam)
	cam.translation = Vector3(0, 12, 0)
	cam.rotation_degrees = Vector3(-22, 40, 0)
	cam.current = true
	print("[sky] shot of ", _scene)
	var sky: Node = t.get_node_or_null("CircuitSky")
	print("[sky] dome=", "yes" if sky != null else "MISSING")
	if sky != null:
		print("[sky] visible=", str(sky.visible), " mat=", str(sky.material_override != null), " aabb=", str(sky.mesh.get_aabb().size))
	var we: Node = t.get_node_or_null("WorldEnvironment")
	if we != null and we.environment != null:
		print("[sky] env bg mode=", we.environment.background_mode)
func _process(_d: float) -> void:
	_n += 1
	if _n == 40:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/sky.png")
		print("[sky] saved")
		get_tree().quit()
