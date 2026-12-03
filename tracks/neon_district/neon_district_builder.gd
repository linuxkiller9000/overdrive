class_name NeonDistrictBuilder
extends Spatial

const TRACK_WIDTH: float = 18.0
const WALL_HEIGHT: float = 2.4

export(String) var look_name: String = "night"
var look: TrackLook

var racing_path: Path
var checkpoints: Array = []
var grid_transforms: Array = []

func _init() -> void:
	look = TrackLook.night()
	add_to_group("track_look")

func _ready() -> void:
	# Race.tscn ships this scene as its default track. When another track is selected,
	# RaceManager swaps it out in its own _ready; building the whole city first only to
	# free it costs load time, memory and a frame spike. Skip the build in that case.
	if _superseded_by_selection():
		print("[NeonDistrict] not the selected track, skipping build")
		return
	look = TrackLook.by_name(look_name)
	_apply_look()
	_build_circuit()

func _superseded_by_selection() -> bool:
	var path: String = Game.selected_track_path
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--track="):
			path = arg.split("=")[1]
	if path == "" or not ResourceLoader.exists(path):
		return false
	var td = load(path)
	if td == null:
		return false
	var want: String = ""
	if ("track_scene_path" in td) and str(td.track_scene_path) != "":
		want = str(td.track_scene_path)
	elif ("scene_path" in td) and str(td.scene_path).begins_with("res://tracks/"):
		want = str(td.scene_path)
	if want == "":
		return false
	return want != str(filename)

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
		env.glow_intensity = look.glow_intensity
		env.glow_strength = look.glow_strength
		env.glow_bloom = look.glow_bloom
	var dl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	if dl != null:
		dl.light_color = look.sun_color
		dl.light_energy = look.sun_energy

func _build_circuit() -> void:
	racing_path = Path.new()
	racing_path.name = "RacingLine"
	var curve: Curve3D = Curve3D.new()
	# ~2.52 km closed loop with 2 high-speed sweepers, 1 hairpin, 1 tunnel, 1 shortcut, 2 ramps
	var pts: Array = [
		Vector3(0, 0, 0),
		Vector3(0, 0, -260),
		Vector3(120, 0, -480),     # Sweeper 1
		Vector3(360, 4, -540),     # Ramp 1 (Big Air)
		Vector3(560, 0, -400),
		Vector3(620, 0, -140),     # Tunnel section
		Vector3(520, 0, 140),      # Hairpin approach
		Vector3(410, 0, 210),      # Hairpin apex
		Vector3(280, 0, 110),      # Sweeper 2 + Barrel-Roll Ramp
		Vector3(110, 0, 220),
		Vector3(0, 0, 140),
		Vector3(0, 0, 0)
	]
	for p in pts:
		curve.add_point(p)
	racing_path.curve = curve
	add_child(racing_path)

	var road_mat: ShaderMaterial = ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/wet_asphalt_gles2.shader"):
		road_mat.shader = load("res://shaders/wet_asphalt_gles2.shader")
		road_mat.set_shader_param("asphalt_color", look.asphalt_color)
		road_mat.set_shader_param("puddle_tint", look.puddle_tint)
		road_mat.set_shader_param("wetness", look.wetness)

	var total_len: float = curve.get_baked_length()
	var step_m: float = 20.0
	var count: int = int(total_len / step_m)
	var bldg_colors: Array = look.bldg_colors
	var neon_colors: Array = look.neon_colors

	for i in range(count):
		var d0: float = i * step_m
		var d1: float = min(total_len, (i + 1) * step_m)
		var p0: Vector3 = curve.interpolate_baked(d0)
		var p1: Vector3 = curve.interpolate_baked(d1)
		var seg_dir: Vector3 = (p1 - p0).normalized()
		var seg_len: float = max(1.0, p0.distance_to(p1))
		var mid: Vector3 = (p0 + p1) * 0.5
		var basis: Basis = Utils.basis_looking_at(seg_dir)

		# Road deck + collision
		_add_box_static(mid - Vector3(0, 0.5, 0), basis, Vector3(TRACK_WIDTH, 1.0, seg_len + 0.5), road_mat)

		# Smooth side barriers: collision only, visual goes into the lit batch
		var right: Vector3 = basis.x
		var wall_col: Color = look.wall_color
		for side_w in [-1.0, 1.0]:
			var wpos: Vector3 = mid + right * side_w * (TRACK_WIDTH * 0.5 + 0.5) + Vector3(0, WALL_HEIGHT * 0.5, 0)
			_add_collision_box(wpos, basis, Vector3(1.0, WALL_HEIGHT, seg_len + 0.5))
			_push_box(wpos, basis, Vector3(1.0, WALL_HEIGHT, seg_len + 0.5), wall_col, false)

		_add_track_furniture(i, mid, basis, neon_colors)

		# Modular city skyline buildings (varied heights/colors to prevent repetition)
		if i % 2 == 0:
			for side in [-1.0, 1.0]:
				var h: float = 18.0 + float((i * 17 + int(side + 2) * 13) % 44)
				var b_pos: Vector3 = mid + right * side * (TRACK_WIDTH * 0.5 + 14.0) + Vector3(0, h * 0.5, 0)
				var b_col: Color = bldg_colors[(i + int(side > 0)) % bldg_colors.size()]
				_push_box(b_pos, basis, Vector3(16.0, h, 16.0), b_col, false)
				if h > 30.0:
					_push_box(b_pos + Vector3(0, h * 0.5 + h * 0.125, 0), basis, Vector3(10.0, h * 0.25, 10.0), b_col, false)
					_push_box(b_pos + Vector3(0, h * 0.5, 0), basis, Vector3(16.4, 0.4, 16.4), b_col.lightened(0.15), false)
				var face_off: Vector3 = right * side * -8.05
				for row in range(5):
					for colw in range(3):
						if ((i * 7 + row * 3 + colw * 5 + int(side > 0) * 11) % 4) == 0:
							continue
						var wy: float = 3.0 + row * 3.4
						if wy > h - 2.0:
							continue
						var wz: float = (float(colw) - 1.0) * 4.6
						var wpos: Vector3 = b_pos + face_off + basis.z * wz + Vector3(0, wy - h * 0.5, 0)
						_push_box(wpos, basis, Vector3(0.14, 1.7, 2.6), look.window_frame_color, false)
						if row % 2 == 1:
							_push_box(wpos + right * side * -0.5 + Vector3(0, -0.95, 0), basis, Vector3(0.9, 0.12, 2.6), look.balcony_color, false)
						var wcol: Color = neon_colors[(i + row) % neon_colors.size()]
						if ((i * 5 + row * 11 + colw * 7 + int(side > 0) * 3) % 6) == 0:
							wcol = look.window_warm_color
						else:
							wcol = wcol.linear_interpolate(Color(1, 1, 1), 0.45)
						var bright: float = 0.5 + float((i * 13 + row * 7 + colw * 3) % 5) * 0.125
						wcol = Color(wcol.r * bright, wcol.g * bright, wcol.b * bright, 1.0)
						_push_box(wpos + right * side * -0.02, basis, Vector3(0.10, 1.3, 2.0), wcol, true)
				var sign_col: Color = neon_colors[(i * 3 + int(side > 0)) % neon_colors.size()]
				var spos: Vector3 = b_pos + face_off + basis.z * -6.2 + Vector3(0, h * 0.22, 0)
				_push_box(spos, basis, Vector3(0.16, h * 0.5, 1.5), sign_col, true)
				var spill_pos: Vector3 = mid + right * side * (TRACK_WIDTH * 0.5 - 3.5) + basis.z * -6.2 + Vector3(0, 0.03, 0)
				for q_idx in range(3):
					var q_scale: float = 1.0 - float(q_idx) * 0.28
					_push_quad(spill_pos + Vector3(0, float(q_idx) * 0.004, 0), basis, Vector2(7.0 * q_scale, 8.0 * q_scale), Color(sign_col.r, sign_col.g, sign_col.b, 0.04))

		# Tunnel roof along segment 55%..68%
		if i > int(count * 0.55) and i < int(count * 0.68):
			_push_box(mid + Vector3(0, 8.5, 0), basis, Vector3(TRACK_WIDTH + 2.0, 1.2, seg_len + 0.5), look.tunnel_roof_color, false)

		# Barrel-roll curved ramp at ~78% lap
		if i == int(count * 0.78):
			var ramp_mat: SpatialMaterial = SpatialMaterial.new()
			ramp_mat.albedo_color = look.ramp_color
			ramp_mat.emission_enabled = true
			ramp_mat.emission = look.ramp_color
			ramp_mat.emission_energy = 1.4
			var ramp_basis: Basis = basis.rotated(basis.x, deg2rad(18.0)).rotated(basis.z, deg2rad(22.0))
			_add_box_static(mid + Vector3(0, 0.8, 0), ramp_basis, Vector3(5.5, 0.5, 14.0), ramp_mat)

		# Checkpoints every ~12%
		if i % int(max(1, count / 8)) == 0:
			checkpoints.append({"index": checkpoints.size(), "position": mid, "forward": seg_dir, "distance": d0})

	# 8-slot starting grid
	for slot in range(8):
		var row: int = slot / 2
		var col: int = slot % 2
		var d: float = fmod(6.0 + row * 9.0, total_len)
		var pos: Vector3 = curve.interpolate_baked(d)
		var ahead: Vector3 = curve.interpolate_baked(fmod(d + 4.0, total_len))
		var b: Basis = Utils.basis_looking_at((ahead - pos).normalized())
		var lateral: float = -3.4 if col == 0 else 3.4
		grid_transforms.append(Transform(b, pos + b.x * lateral + Vector3(0, 0.45, 0)))

	# Corner chevron boards at three sharp turns (sweeper 1, hairpin approach, hairpin apex)
	for turn_frac in [0.25, 0.62, 0.70]:
		var ti: int = int(count * turn_frac)
		var td0: float = ti * step_m
		var td1: float = min(total_len, (ti + 1) * step_m)
		var tp0: Vector3 = curve.interpolate_baked(td0)
		var tp1: Vector3 = curve.interpolate_baked(td1)
		var t_mid: Vector3 = (tp0 + tp1) * 0.5
		var t_basis: Basis = Utils.basis_looking_at((tp1 - tp0).normalized())
		var outside_x: Vector3 = -t_basis.x * (TRACK_WIDTH * 0.5 + 0.2)
		for b_idx in range(6):
			var bz: float = (float(b_idx) - 2.5) * 3.0
			var bcol: Color = look.chevron_a if b_idx % 2 == 0 else look.chevron_b
			_push_box(t_mid + outside_x + t_basis.z * bz + Vector3(0, 2.2, 0), t_basis, Vector3(0.12, 1.6, 2.4), bcol, false)

	# Braking markers at 100/50/25 m before the hairpin
	var hairpin_d: float = float(int(count * 0.70)) * step_m
	for offset_m in [100.0, 50.0, 25.0]:
		var md: float = fmod(hairpin_d - offset_m + total_len, total_len)
		var mp: Vector3 = curve.interpolate_baked(md)
		var ma: Vector3 = curve.interpolate_baked(fmod(md + 2.0, total_len))
		var mb: Basis = Utils.basis_looking_at((ma - mp).normalized())
		_push_box(mp + Vector3(0, 0.03, 0), mb, Vector3(TRACK_WIDTH * 0.3, 0.03, 0.4), look.braking_marker_color, true)

	_flush_batches()

func _add_box_static(pos: Vector3, basis: Basis, size: Vector3, mat: Material) -> void:
	var sb: StaticBody = StaticBody.new()
	sb.transform = Transform(basis, pos)
	var cs: CollisionShape = CollisionShape.new()
	var box: BoxShape = BoxShape.new()
	box.extents = size * 0.5
	cs.shape = box
	sb.add_child(cs)
	var mi: MeshInstance = MeshInstance.new()
	var cm: CubeMesh = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = mat
	sb.add_child(mi)
	add_child(sb)

func _add_collision_box(pos: Vector3, basis: Basis, size: Vector3) -> void:
	var sb: StaticBody = StaticBody.new()
	sb.transform = Transform(basis, pos)
	var cs: CollisionShape = CollisionShape.new()
	var box: BoxShape = BoxShape.new()
	box.extents = size * 0.5
	cs.shape = box
	sb.add_child(cs)
	add_child(sb)

func _add_visual_box(pos: Vector3, basis: Basis, size: Vector3, mat: Material) -> void:
	var mi: MeshInstance = MeshInstance.new()
	mi.transform = Transform(basis, pos)
	var cm: CubeMesh = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = mat
	add_child(mi)

# ---------------------------------------------------------------------------
# Batched city geometry: every wall, building, window and neon sign is merged
# into two ArrayMeshes (one lit, one unshaded), so the district costs two draw
# calls instead of hundreds of separate MeshInstance nodes.
# ---------------------------------------------------------------------------
var _lit_pos: PoolVector3Array = PoolVector3Array()
var _lit_nrm: PoolVector3Array = PoolVector3Array()
var _lit_col: PoolColorArray = PoolColorArray()
var _glow_pos: PoolVector3Array = PoolVector3Array()
var _glow_nrm: PoolVector3Array = PoolVector3Array()
var _glow_col: PoolColorArray = PoolColorArray()
var _soft_pos: PoolVector3Array = PoolVector3Array()
var _soft_nrm: PoolVector3Array = PoolVector3Array()
var _soft_col: PoolColorArray = PoolColorArray()

const FACE_CORNERS: Array = [
	[Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)],
	[Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)],
	[Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
	[Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)],
	[Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, -1, 1)],
	[Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)],
]
const FACE_NORMALS: Array = [
	Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0),
	Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1),
]

func _push_box(pos: Vector3, basis: Basis, size: Vector3, color: Color, glow: bool) -> void:
	var t: Transform = Transform(basis, pos)
	var half: Vector3 = size * 0.5
	for f in range(6):
		var n: Vector3 = basis.xform(FACE_NORMALS[f]).normalized()
		var corners: Array = FACE_CORNERS[f]
		var a: Vector3 = t.xform(Vector3(corners[0].x * half.x, corners[0].y * half.y, corners[0].z * half.z))
		var b: Vector3 = t.xform(Vector3(corners[1].x * half.x, corners[1].y * half.y, corners[1].z * half.z))
		var c: Vector3 = t.xform(Vector3(corners[2].x * half.x, corners[2].y * half.y, corners[2].z * half.z))
		var d: Vector3 = t.xform(Vector3(corners[3].x * half.x, corners[3].y * half.y, corners[3].z * half.z))
		for tri in [[a, b, c], [a, c, d]]:
			for v in tri:
				if glow:
					_glow_pos.append(v)
					_glow_nrm.append(n)
					_glow_col.append(color)
				else:
					_lit_pos.append(v)
					_lit_nrm.append(n)
					_lit_col.append(color)


func _add_track_furniture(i: int, mid: Vector3, basis: Basis, neon_colors: Array) -> void:
	# Everything here is batched: no extra draw calls, no extra nodes.
	var up: Vector3 = Vector3(0, 1, 0)
	# centre lane dashes
	if i % 2 == 0:
		_push_box(mid + up * 0.02, basis, Vector3(0.30, 0.04, 2.6), look.lane_dash_color, true)
	# start/finish checker band
	if i == 0:
		for c in range(18):
			for r in range(2):
				var x: float = -TRACK_WIDTH * 0.5 + 0.5 + c * 1.0
				var col: Color = look.checker_light if (c + r) % 2 == 0 else look.checker_dark
				_push_box(mid + basis.x * x + basis.z * (r * 0.55 - 0.28) + up * 0.03, basis,
						Vector3(0.95, 0.04, 0.52), col, false)
	# lamp posts, alternating sides, with a fake pool of light on the asphalt
	if i % 3 == 0:
		var side: float = 1.0 if int(i / 3) % 2 == 0 else -1.0
		var base: Vector3 = mid + basis.x * side * (TRACK_WIDTH * 0.5 - 0.9) + up * 3.6
		_push_box(base, basis, Vector3(0.20, 7.2, 0.20), look.lamp_pole_color, false)
		_push_box(base + up * 3.5 - basis.x * side * 0.8, basis, Vector3(2.2, 0.20, 0.55), look.lamp_head_color, true)
	# gantry over the road every 240 m
	if i % 12 == 4:
		var half: float = TRACK_WIDTH * 0.5 + 0.9
		var variant: int = (i / 12) % 3
		var g_col: Color = neon_colors[i % neon_colors.size()]
		if variant == 2:
			_push_box(mid + basis.x * half + up * 4.2, basis, Vector3(0.5, 8.4, 0.5), look.gantry_color, false)
			_push_box(mid + basis.x * (half * 0.25) + up * 8.0, basis, Vector3(half * 1.6, 0.7, 0.5), look.gantry_color, false)
			_push_box(mid + basis.x * (half * 0.25) + up * 7.4, basis, Vector3(half * 1.4, 0.16, 0.62), g_col, true)
		else:
			for s in [-1.0, 1.0]:
				_push_box(mid + basis.x * s * half + up * 4.2, basis, Vector3(0.5, 8.4, 0.5), look.gantry_color, false)
			_push_box(mid + up * 8.2, basis, Vector3(half * 2.0, 0.9, 0.5), look.gantry_color, false)
			_push_box(mid + up * 7.5, basis, Vector3(half * 1.8, 0.16, 0.62), g_col, true)
			if variant == 1:
				_push_box(mid + up * 6.95, basis, Vector3(half * 2.0, 0.35, 0.4), look.gantry_color, false)
				_push_box(mid + up * 6.68, basis, Vector3(half * 1.8, 0.14, 0.52), g_col, true)

func _push_quad(pos: Vector3, basis: Basis, size_xz: Vector2, color: Color) -> void:
	# Soft-edged: an N x N grid whose vertex alpha falls to zero at the border, so the
	# additive quad fades out instead of showing a hard-edged rectangle.
	var t: Transform = Transform(basis, pos)
	var n: Vector3 = basis.xform(Vector3(0, 1, 0)).normalized()
	var N: int = 8
	for gx in range(N):
		for gz in range(N):
			var pts: Array = []
			for corner in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u: float = float(gx + corner[0]) / float(N) * 2.0 - 1.0
				var w: float = float(gz + corner[1]) / float(N) * 2.0 - 1.0
				var r: float = clamp(sqrt(u * u + w * w), 0.0, 1.0)
				var fall: float = (1.0 - r) * (1.0 - r)
				var c: Color = Color(color.r, color.g, color.b, color.a * fall)
				pts.append([t.xform(Vector3(u * size_xz.x * 0.5, 0.0, w * size_xz.y * 0.5)), c])
			for idx in [0, 1, 2, 0, 2, 3]:
				_soft_pos.append(pts[idx][0])
				_soft_nrm.append(n)
				_soft_col.append(pts[idx][1])

func _flush_batches() -> void:
	_add_batch("CityLit", _lit_pos, _lit_nrm, _lit_col, false)
	_add_batch("CityNeon", _glow_pos, _glow_nrm, _glow_col, true)
	_add_soft_batch("CityGlow", _soft_pos, _soft_nrm, _soft_col)
	_lit_pos = PoolVector3Array(); _lit_nrm = PoolVector3Array(); _lit_col = PoolColorArray()
	_glow_pos = PoolVector3Array(); _glow_nrm = PoolVector3Array(); _glow_col = PoolColorArray()
	_soft_pos = PoolVector3Array(); _soft_nrm = PoolVector3Array(); _soft_col = PoolColorArray()

func _add_batch(node_name: String, pos: PoolVector3Array, nrm: PoolVector3Array, col: PoolColorArray, glow: bool) -> void:
	if pos.size() == 0:
		return
	var arrays: Array = []
	arrays.resize(ArrayMesh.ARRAY_MAX)
	arrays[ArrayMesh.ARRAY_VERTEX] = pos
	arrays[ArrayMesh.ARRAY_NORMAL] = nrm
	arrays[ArrayMesh.ARRAY_COLOR] = col
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: Material = null
	if not glow and ResourceLoader.exists("res://shaders/city_lit_gles2.shader"):
		var smat: ShaderMaterial = ShaderMaterial.new()
		smat.shader = load("res://shaders/city_lit_gles2.shader")
		smat.set_shader_param("spill_color", look.spill_color)
		mat = smat
	else:
		var spmat: SpatialMaterial = SpatialMaterial.new()
		spmat.vertex_color_use_as_albedo = true
		if glow:
			spmat.flags_unshaded = true
		else:
			spmat.roughness = 0.92
			spmat.metallic = 0.05
		mat = spmat
	var mi: MeshInstance = MeshInstance.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	print("[NeonDistrict] %s batch: %d verts, 1 draw call" % [node_name, pos.size()])

func _add_soft_batch(node_name: String, pos: PoolVector3Array, nrm: PoolVector3Array, col: PoolColorArray) -> void:
	if pos.size() == 0:
		return
	var arrays: Array = []
	arrays.resize(ArrayMesh.ARRAY_MAX)
	arrays[ArrayMesh.ARRAY_VERTEX] = pos
	arrays[ArrayMesh.ARRAY_NORMAL] = nrm
	arrays[ArrayMesh.ARRAY_COLOR] = col
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.flags_vertex_lighting = false
	mat.vertex_color_use_as_albedo = true
	mat.flags_do_not_receive_shadows = true
	var mi: MeshInstance = MeshInstance.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	print("[NeonDistrict] %s batch: %d verts, 1 draw call" % [node_name, pos.size()])
