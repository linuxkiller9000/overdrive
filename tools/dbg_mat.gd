extends Spatial
# paint each atlas material a flat debug colour to identify which surface is the road
var _f: int = 0
var _cam: Camera

func _ready() -> void:
	var t: Spatial = load("res://tracks/spa/Spa.tscn").instance()
	add_child(t)
	_tint(t)
	_cam = Camera.new()
	_cam.translation = Vector3(1930.02, 55.45, -323.19)
	_cam.look_at(Vector3(1966.72, 53.60, -323.19), Vector3.UP)
	_cam.far = 700.0
	add_child(_cam)
	_cam.current = true

func _tint(n: Node) -> void:
	if n is MeshInstance:
		var mi: MeshInstance = n as MeshInstance
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var nm: String = mi.mesh.surface_get_name(i)
				var m: SpatialMaterial = SpatialMaterial.new()
				m.flags_unshaded = true
				m.albedo_texture = null
				if nm.begins_with("atlas_o0"):
					m.albedo_color = Color(1, 0, 1)      # magenta
				elif nm.begins_with("atlas_o1"):
					m.albedo_color = Color(0, 1, 0)      # green
				elif nm.begins_with("atlas_a0"):
					m.albedo_color = Color(0, 0.3, 1)    # blue
				elif nm.begins_with("color"):
					m.albedo_color = Color(1, 1, 0)      # yellow
				else:
					m.albedo_color = Color(0.2, 0.2, 0.2)  # dark grey = singles
				mi.set_surface_material(i, m)
	for c in n.get_children():
		_tint(c)

func _process(_d: float) -> void:
	_f += 1
	if _f == 6:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/dbg_mat.png")
		print("[DBG] saved")
		get_tree().quit()
