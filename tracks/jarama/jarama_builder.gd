class_name JaramaBuilder
extends Spatial

# Circuito del Jarama (Speed Dreams track by Leandro Vergara, CC-BY-4.0, see CREDITS.md).
# Same interface as NeonDistrictBuilder: racing_path, checkpoints, grid_transforms.
# GLES2 safe: plain SpatialMaterials, no extra lights, ~256 surfaces after merging.

export(String) var look_name: String = "day"
var look: TrackLook

var racing_path: Path
var checkpoints: Array = []
var grid_transforms: Array = []

const MESH_DIR: String = "res://tracks/jarama/mesh/"
const TEX_DIR: String = "res://tracks/jarama/tex/"
const CHECKPOINT_SPACING_M: float = 160.0
const ALPHA_HINTS: Array = ["_n", "arbor", "people", "fence"]
# Surfaces the cars drive on or hit. Everything else (trees, signs, tents) is visual only.
const COLLIDE_PREFIXES: Array = ["ja-asphalt", "ja-grass", "ja-curb", "curb", "dirt", "grass", "tr-bar", "tr-barrier", "chm-metal", "barrier"]

var _mat_cache: Dictionary = {}
var culler: ChunkCuller

func _init() -> void:
	look = TrackLook.day()
	add_to_group("track_look")

func _ready() -> void:
	look = TrackLook.by_name(look_name)
	_apply_look()
	_build_path()
	_build_meshes()

func _apply_look() -> void:
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		var env: Environment = we.environment
		env.background_color = look.background_color
		env.ambient_light_color = look.ambient_color
		env.ambient_light_energy = look.ambient_energy
		env.fog_enabled = look.fog_enabled
		env.fog_color = look.fog_color
		env.fog_depth_begin = look.fog_begin
		env.fog_depth_end = look.fog_end
		env.glow_enabled = look.glow_enabled
	var dl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	if dl != null:
		dl.light_color = look.sun_color
		dl.light_energy = look.sun_energy

func _build_path() -> void:
	var f: File = File.new()
	f.open("res://tracks/jarama/centerline.json", File.READ)
	var data: Dictionary = parse_json(f.get_as_text())
	f.close()
	var pts: Array = data["points"]
	racing_path = Path.new()
	racing_path.name = "RacingLine"
	var curve: Curve3D = Curve3D.new()
	# every second point (~7 m), closed back to the start
	for i in range(0, pts.size(), 2):
		var p: Array = pts[i]
		curve.add_point(Vector3(p[0], p[1], p[2]))
	var p0: Array = pts[0]
	curve.add_point(Vector3(p0[0], p0[1], p0[2]))
	racing_path.curve = curve
	add_child(racing_path)

	var total_len: float = curve.get_baked_length()
	var n_cp: int = int(max(8, round(total_len / CHECKPOINT_SPACING_M)))
	for k in range(n_cp):
		var d: float = total_len * float(k) / float(n_cp)
		var pos: Vector3 = curve.interpolate_baked(d)
		var ahead: Vector3 = curve.interpolate_baked(fmod(d + 4.0, total_len))
		checkpoints.append({"index": k, "position": pos, "forward": (ahead - pos).normalized(), "distance": d})

	# 8-slot grid just past the line (LapTracker expects checkpoint 0 to be behind the grid)
	for slot in range(8):
		var row: int = slot / 2
		var col: int = slot % 2
		var dd: float = fmod(6.0 + row * 9.0, total_len)
		var pos2: Vector3 = curve.interpolate_baked(dd)
		var ahead2: Vector3 = curve.interpolate_baked(fmod(dd + 4.0, total_len))
		var b: Basis = Utils.basis_looking_at((ahead2 - pos2).normalized())
		var lateral: float = -2.6 if col == 0 else 2.6
		grid_transforms.append(Transform(b, pos2 + b.x * lateral + Vector3(0, 0.45, 0)))

func _mat_for(mname: String) -> Material:
	if _mat_cache.has(mname):
		return _mat_cache[mname]
	var two: bool = mname.ends_with("__2s")
	var stem: String = mname.replace("__2s", "")
	var m: SpatialMaterial = SpatialMaterial.new()
	var path: String = TEX_DIR + stem + ".png"
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	else:
		m.albedo_color = Color(0.55, 0.55, 0.58)
	for h in ALPHA_HINTS:
		if stem.find(h) != -1:
			m.flags_transparent = true
			m.params_use_alpha_scissor = true
			m.params_alpha_scissor_threshold = 0.5
	if two:
		m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	m.roughness = 0.92
	m.metallic = 0.0
	_mat_cache[mname] = m
	return m

func _collides(mname: String) -> bool:
	var stem: String = mname.replace("__2s", "")
	for p in COLLIDE_PREFIXES:
		if stem.begins_with(p):
			return true
	return false

func _build_meshes() -> void:
	var f: File = File.new()
	f.open(MESH_DIR + "manifest.json", File.READ)
	var data: Dictionary = parse_json(f.get_as_text())
	f.close()
	var col_faces: PoolVector3Array = PoolVector3Array()
	var surfaces: int = 0
	culler = ChunkCuller.new()
	culler.name = "ChunkCuller"
	culler.enabled = false  # no-op vs engine frustum culling, see report; kept for reference
	add_child(culler)
	for c in data["chunks"]:
		var mesh: Mesh = load(MESH_DIR + c["name"] + ".obj") as Mesh
		if mesh == null:
			push_warning("Jarama chunk missing: " + str(c["name"]))
			continue
		var mi: MeshInstance = MeshInstance.new()
		mi.mesh = mesh
		for i in range(mesh.get_surface_count()):
			var orig: Material = mesh.surface_get_material(i)
			var key: String = orig.resource_name if orig != null and orig.resource_name != "" else mesh.surface_get_name(i)
			mi.set_surface_material(i, _mat_for(key))
			surfaces += 1
			if _collides(key):
				var arr: Array = mesh.surface_get_arrays(i)
				var verts: PoolVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx = arr[Mesh.ARRAY_INDEX]
				if idx != null and idx.size() > 0:
					for ii in idx:
						col_faces.append(verts[ii])
				else:
					col_faces.append_array(verts)
		add_child(mi)
		culler.register(mi)
	if col_faces.size() >= 3:
		var sb: StaticBody = StaticBody.new()
		sb.name = "TrackCollision"
		var cs: CollisionShape = CollisionShape.new()
		var shape: ConcavePolygonShape = ConcavePolygonShape.new()
		shape.set_faces(col_faces)
		cs.shape = shape
		sb.add_child(cs)
		add_child(sb)
	print("[Jarama] chunks=", data["chunks"].size(), " surfaces=", surfaces, " collision_tris=", col_faces.size() / 3, " cps=", checkpoints.size(), " len=", racing_path.curve.get_baked_length())
