class_name DijonBuilder
extends Spatial

# Dijon-Prenois (Speed Dreams "dijon" track by Leandro Vergara (leillo1975), CC-BY-4.0,
# see CREDITS.md). Historic French circuit, 3.80 km, the long Parabolique sweeper and
# the tight first-gear complex before the pits. Converted with tools/ac3d_to_atlas.py: non-tiling textures
# are packed into 1024px atlas pages, big ground textures stay standalone.
# Same interface as NeonDistrictBuilder: racing_path, checkpoints, grid_transforms.
# GLES2 safe: plain SpatialMaterials, one directional light, no extra lights.

export(String) var look_name: String = "dijon"
var look: TrackLook

var racing_path: Path
var checkpoints: Array = []
var grid_transforms: Array = []

const VisualCollision = preload("res://tracks/visual_collision.gd")
const MESH_DIR: String = "res://tracks/dijon/mesh/"
const TEX_DIR: String = "res://tracks/dijon/tex/"
const CHECKPOINT_SPACING_M: float = 160.0
# Distance culling: the look fogs out at 480 m, so chunks further than this from the
# camera (centre distance, 30 m hysteresis in ChunkCuller) stay hidden.
const CULL_DIST_M: float = 440.0
# Physics comes from col_<chunk>.obj files written by the converter (road, kerbs,
# grass, gravel, barriers, tirewalls). chm-metal catch fencing is excluded on purpose:
# 23k tris of trimesh physics is not worth it, and the barrier surfaces still collide.

var _mat_cache: Dictionary = {}
var _mat_info: Dictionary = {}
var culler: ChunkCuller

func _init() -> void:
	look = TrackLook.dijon()
	add_to_group("track_look")

const CircuitSkyScript = preload("res://tracks/circuit_sky.gd")
const REAL_DRESSING = preload("res://tracks/real_dressing.gd")

func _ready() -> void:
	look = TrackLook.by_name(look_name)
	_apply_look()
	add_child(CircuitSkyScript.create(look, get_node_or_null("DirectionalLight") as DirectionalLight))
	_build_path()
	_build_meshes()
	_dress_after_physics()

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
		# shadows on, proc tracks' proven settings; alpha-scissor cards do not cast
		# (they are split out in _build_meshes, cast_shadow is per-instance)
		dl.shadow_enabled = true
		dl.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_2_SPLITS
		dl.directional_shadow_max_distance = 130.0
		dl.shadow_bias = 0.08

func _build_path() -> void:
	var f: File = File.new()
	f.open("res://tracks/dijon/centerline.json", File.READ)
	var data: Dictionary = parse_json(f.get_as_text())
	f.close()
	var pts: Array = data["points"]
	racing_path = Path.new()
	racing_path.name = "RacingLine"
	var curve: Curve3D = Curve3D.new()
	# every second point (~8 m), closed back to the start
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
	var key: String = mname.replace("__2s", "")
	var m: SpatialMaterial = SpatialMaterial.new()
	var inf: Dictionary = _mat_info.get(key, _mat_info.get(mname, {}))
	var kind: String = str(inf.get("kind", ""))
	var is_tree: bool = false
	if kind == "color" or key == "color":
		var c: Array = inf.get("color", [0.55, 0.55, 0.58])
		# sign faces and painted panels: keep them light and neutral so they read as
		# signage rather than as a texture that failed to load
		var cc: Color = Color(c[0], c[1], c[2])
		if cc.v < 0.72:
			cc = cc.linear_interpolate(Color(0.82, 0.82, 0.79), 0.78)
		# quantise: surfaces that used to share one grey material must not turn into
		# one material each, or the draw calls climb for nothing
		cc = Color(round(cc.r * 8.0) / 8.0, round(cc.g * 8.0) / 8.0, round(cc.b * 8.0) / 8.0)
		m.albedo_color = cc
	else:
		var tex_path: String = TEX_DIR + str(inf.get("tex", ""))
		if ResourceLoader.exists(tex_path):
			m.albedo_texture = load(tex_path)
		else:
			m.albedo_color = Color(0.55, 0.55, 0.58)
		if bool(inf.get("alpha", false)):
			m.flags_transparent = true
			m.params_use_alpha_scissor = true
			m.params_alpha_scissor_threshold = 0.5
		# Photo textures were shot under a different sun: dry grass reads straw-yellow in
		# our daylight and tarmac reads chalk-white, so pull both to how they look on a
		# real sunny day. albedo_color multiplies the texture, so the detail survives.
		# Tree cards are a grey-green cutout with black in the transparent pixels, so at
		# any distance the treeline reads as a dark smudge. A little self-illumination in
		# the foliage colour lifts it back to a green wall without touching the shadows.
		var texn: String = str(inf.get("tex", "")).to_lower()
		is_tree = texn.find("tree") != -1 or texn.find("leaf") != -1
		if key.find("grass") != -1:
			m.albedo_color = Color(0.70, 0.88, 0.56)
		elif key.find("asphalt") != -1 or key.find("road") != -1 or key.find("tarmac") != -1:
			m.albedo_color = Color(0.74, 0.76, 0.78)
	if two:
		m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	# a touch of self-illumination: faces turned away from the sun (billboard backs,
	# stand fronts) otherwise read as black slabs from the chase camera
	m.emission_enabled = true
	m.emission = m.albedo_color * 0.12 if (kind == "color" or key == "color") else Color(0.16, 0.16, 0.17)
	if is_tree:
		m.emission = Color(0.30, 0.38, 0.22)
	m.emission_energy = 1.0
	m.roughness = 0.92
	m.metallic = 0.0
	_mat_cache[mname] = m
	return m

func _build_meshes() -> void:
	var f: File = File.new()
	f.open(MESH_DIR + "manifest.json", File.READ)
	var data: Dictionary = parse_json(f.get_as_text())
	f.close()
	_mat_info = data.get("materials", {})
	var col_faces: PoolVector3Array = PoolVector3Array()
	var surfaces: int = 0
	culler = ChunkCuller.new()
	culler.name = "ChunkCuller"
	culler.enabled = true
	culler.max_distance = CULL_DIST_M
	add_child(culler)
	for c in data["chunks"]:
		var mesh: Mesh = load(MESH_DIR + c["name"] + ".obj") as Mesh
		if mesh == null:
			push_warning("Dijon chunk missing: " + str(c["name"]))
			continue
		var mi: MeshInstance = MeshInstance.new()
		mi.mesh = mesh
		# Alpha-scissor surfaces (tree cards, fences, crowd) cast blocky, speckled
		# shadows: the depth pass runs the same scissor at atlas resolution. The proc
		# tracks' proven recipe is that cards do not cast, so those surfaces are split
		# into their own MeshInstance with casting off; cast_shadow is per-instance.
		var has_alpha: bool = false
		for i in range(mesh.get_surface_count()):
			var o0: Material = mesh.surface_get_material(i)
			var k0: String = o0.resource_name if o0 != null and o0.resource_name != "" else mesh.surface_get_name(i)
			var inf0: Dictionary = _mat_info.get(k0.replace("__2s", ""), _mat_info.get(k0, {}))
			if bool(inf0.get("alpha", false)):
				has_alpha = true
				break
		var alpha_mi: MeshInstance = null
		if has_alpha:
			alpha_mi = MeshInstance.new()
			alpha_mi.mesh = ArrayMesh.new()
			alpha_mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
			mi.mesh = ArrayMesh.new()
		for i in range(mesh.get_surface_count()):
			var orig: Material = mesh.surface_get_material(i)
			var key: String = orig.resource_name if orig != null and orig.resource_name != "" else mesh.surface_get_name(i)
			var inf: Dictionary = _mat_info.get(key.replace("__2s", ""), _mat_info.get(key, {}))
			var dst: MeshInstance = alpha_mi if (has_alpha and bool(inf.get("alpha", false))) else mi
			var si: int = i
			if has_alpha:
				dst.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
				si = dst.mesh.get_surface_count() - 1
				dst.mesh.surface_set_name(si, mesh.surface_get_name(i))
			dst.set_surface_material(si, _mat_for(key))
			surfaces += 1
			if VisualCollision.is_solid_surface(key):
				col_faces.append_array(VisualCollision.faces_of(mesh, i, key))
			# The converter's col_*.obj left the driving surface itself out (every
			# centreline sample sat in a hole, so cars fell through the road). The
			# asphalt surfaces collide straight from the visual mesh instead.
			var kl: String = key.to_lower()
			if kl.find("asphalt") != -1 or kl.find("aphalt") != -1 or kl.find("road") != -1:
				var rarr: Array = mesh.surface_get_arrays(i)
				var rv: PoolVector3Array = rarr[Mesh.ARRAY_VERTEX]
				var ri: PoolIntArray = rarr[Mesh.ARRAY_INDEX]
				if ri != null and ri.size() > 0:
					for rk in ri:
						col_faces.append(rv[rk])
				else:
					col_faces.append_array(rv)
		if alpha_mi != null:
			add_child(alpha_mi)
			culler.register(alpha_mi)
		add_child(mi)
		culler.register(mi)
		var col_mesh: Mesh = load(MESH_DIR + "col_%d_%d.obj" % [c["ix"], c["iz"]]) as Mesh
		if col_mesh != null:
			var carr: Array = col_mesh.surface_get_arrays(0)
			var cverts: PoolVector3Array = carr[Mesh.ARRAY_VERTEX]
			var cidx: PoolIntArray = carr[Mesh.ARRAY_INDEX]
			if cidx != null and cidx.size() > 0:
				for ci in cidx:
					col_faces.append(cverts[ci])
			else:
				col_faces.append_array(cverts)
	if col_faces.size() >= 3:
		var sb: StaticBody = StaticBody.new()
		sb.name = "TrackCollision"
		var cs: CollisionShape = CollisionShape.new()
		var shape: ConcavePolygonShape = ConcavePolygonShape.new()
		shape.set_faces(col_faces)
		cs.shape = shape
		sb.add_child(cs)
		add_child(sb)
	print("[Dijon] chunks=", data["chunks"].size(), " surfaces=", surfaces, " collision_tris=", col_faces.size() / 3, " cps=", checkpoints.size(), " len=", racing_path.curve.get_baked_length())

func _dress_after_physics() -> void:
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	# The converted treelines are alpha billboards: fine at 80 m, a dark smudge at 20 m.
	# Solid cone trees close to the road carry the near field, the billboards stay behind.
	REAL_DRESSING.add_forest(self, racing_path, 0.0, 0.95, 5150, 13.0, 105.0, [Color(0.13, 0.23, 0.10), Color(0.16, 0.27, 0.12), Color(0.11, 0.20, 0.09), Color(0.18, 0.30, 0.13)])
