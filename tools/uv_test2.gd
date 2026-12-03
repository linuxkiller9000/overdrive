extends Spatial
# Unshaded render of the Spa start chunk: separates UV/material faults from lighting.
var _f: int = 0

func _ready() -> void:
	var t: Spatial = load("res://tracks/spa/Spa.tscn").instance()
	add_child(t)
	# force every material unshaded, keep the texture
	_unshade(t)

func _unshade(n: Node) -> void:
	if n is MeshInstance:
		var mi: MeshInstance = n as MeshInstance
		for i in range(mi.mesh.get_surface_count()):
			var m = mi.get_surface_material(i)
			if m is SpatialMaterial:
				var u: SpatialMaterial = m.duplicate()
				u.flags_unshaded = true
				mi.set_surface_material(i, u)
	for c in n.get_children():
		_unshade(c)
	var cam: Camera = Camera.new()
	cam.translation = Vector3(1901.41, 55.0, -315.0)
	cam.look_at(Vector3(1901.41, 50.0, -360.0), Vector3.UP)
	cam.far = 700.0
	add_child(cam)
	cam.current = true

func _process(_d: float) -> void:
	_f += 1
	if _f == 6:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/uv_test2.png")
		print("[UVTEST2] saved")
		get_tree().quit()
