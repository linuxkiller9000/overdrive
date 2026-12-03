extends Spatial
# UV convention probe: maps a quad onto the AMAMI TYRES rect of atlas_o0
# (x 437..505, y 268..330 of 1024) with vt v=0 at the rect TOP edge (PIL y-down).
# If the render shows AMAMI upright, Godot samples v down (y = v * texH).
var _f: int = 0

func _ready() -> void:
	var mi: MeshInstance = MeshInstance.new()
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u0: float = 712.0 / 1024.0
	var u1: float = 968.0 / 1024.0
	var v0: float = 680.0 / 1024.0
	var v1: float = 936.0 / 1024.0
	var pts: Array = [
		[Vector3(-1, 1, -4), Vector2(u0, v0)],
		[Vector3(1, 1, -4), Vector2(u1, v0)],
		[Vector3(1, -1, -4), Vector2(u1, v1)],
		[Vector3(-1, -1, -4), Vector2(u0, v1)],
	]
	for tri in [[0, 1, 2], [0, 2, 3]]:
		for i in tri:
			st.add_uv(pts[i][1])
			st.add_vertex(pts[i][0])
	st.generate_normals()
	mi.mesh = st.commit()
	var m: SpatialMaterial = SpatialMaterial.new()
	m.albedo_texture = load("res://tracks/spa/tex/atlas_o0.png")
	m.flags_unshaded = true
	m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	mi.material_override = m
	add_child(mi)
	var cam: Camera = Camera.new()
	cam.current = true
	add_child(cam)

func _process(_d: float) -> void:
	_f += 1
	if _f == 5:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/uv_test.png")
		print("[UVTEST] saved")
		get_tree().quit()
