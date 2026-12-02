class_name ProcJaramaBuilder
extends JaramaBuilder

# Jarama layout as data (centreline from the Speed Dreams mesh, CC-BY-4.0 Leandro Vergara), all
# geometry and textures generated here. No third-party meshes or textures are used for rendering.

export(float) var d_start: float = 0.0
export(float) var d_end: float = 0.0     # 0 = whole lap
const BARRIER_LAT: float = 12.0
const ROAD_HALF: float = 6.0
const FAR: float = 90.0

var _pts: Array = []
var _fwd: Array = []
var _dist: Array = []
var _i0: int = 0
var _i1: int = 0

func _ready() -> void:
	look = TrackLook.day()
	# afternoon Spanish sun: warm key light, hazy horizon, long visibility
	look.sky_top = Color(0.17, 0.38, 0.74, 1.0)
	look.sky_horizon = Color(0.80, 0.84, 0.86, 1.0)
	look.sky_ground = Color(0.55, 0.57, 0.52, 1.0)
	look.background_color = Color(0.80, 0.84, 0.86, 1.0)
	look.fog_color = Color(0.78, 0.82, 0.85, 1.0)
	look.fog_begin = 90.0
	look.fog_end = 2200.0
	look.ambient_color = Color(0.62, 0.72, 0.88, 1.0)
	look.ambient_energy = 0.55
	look.sun_color = Color(1.0, 0.91, 0.76, 1.0)
	look.sun_energy = 1.55
	_apply_look()
	var we: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		we.environment.tonemap_exposure = 1.0
		we.environment.adjustment_enabled = true
		we.environment.adjustment_contrast = 1.06
		we.environment.adjustment_saturation = 1.08
	var dl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	if dl != null:
		dl.rotation_degrees = Vector3(-34.0, -62.0, 0.0)
		dl.shadow_enabled = not ("--noshadow" in OS.get_cmdline_args())
		dl.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
		dl.directional_shadow_max_distance = 130.0
		dl.shadow_bias = 0.08
	# NOTE: JaramaBuilder._ready already ran _build_path() and (our override of) _build_meshes().
	# Godot 3 calls _ready of every script in the chain, so do not build again here.
	_build_sky(dl)

var _sky: MeshInstance

func _build_sky(dl: DirectionalLight) -> void:
	_sky = MeshInstance.new()
	_sky.name = "ProcSky"
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 560.0
	sph.height = 1120.0
	sph.radial_segments = 32
	sph.rings = 16
	_sky.mesh = sph
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://tracks/procedural/sky.shader")
	m.set_shader_param("top_color", look.sky_top)
	m.set_shader_param("horizon_color", look.sky_horizon)
	if dl != null:
		m.set_shader_param("sun_dir", dl.transform.basis.z)
	_sky.material_override = m
	_sky.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)

func _process(_dt: float) -> void:
	if _sky == null:
		return
	var cam: Camera = get_viewport().get_camera()
	if cam == null:
		return
	_sky.global_transform = Transform(Basis(), cam.global_transform.origin)
	var old: Node = cam.get_node_or_null("SkyDome")
	if old != null and old is Spatial:
		(old as Spatial).visible = false

func _idx(d: float) -> int:
	var r: int = _i0
	for i in range(_i0, _i1 + 1):
		if _dist[i] <= d:
			r = i
	return r

func _at(d: float) -> Array:
	var i: int = _idx(d)
	return [_pts[i], _fwd[i]]

func _build_meshes() -> void:
	var f: File = File.new()
	f.open("res://tracks/jarama/centerline.json", File.READ)
	var data: Dictionary = parse_json(f.get_as_text())
	f.close()
	var raw: Array = data["points"]
	var acc: float = 0.0
	for i in range(raw.size()):
		var p: Array = raw[i]
		var v: Vector3 = Vector3(p[0], p[1], p[2])
		if i > 0:
			acc += _pts[i - 1].distance_to(v)
		_pts.append(v)
		_dist.append(acc)
	var total: float = acc
	var pts: Array = _pts
	var dist: Array = _dist
	_i0 = 0
	_i1 = pts.size() - 2
	if d_end > 0.0:
		for i in range(pts.size() - 1):
			if dist[i] <= d_start:
				_i0 = i
			if dist[i] <= d_end:
				_i1 = i
	for i in range(pts.size()):
		var a: Vector3 = pts[max(0, i - 2)]
		var b: Vector3 = pts[min(pts.size() - 1, i + 2)]
		_fwd.append(Vector3(b.x - a.x, 0, b.z - a.z).normalized())
	var fwd: Array = _fwd
	var i0: int = _i0
	var i1: int = _i1
	var corner: Array = []
	for i in range(pts.size()):
		var a2: Vector3 = fwd[max(0, i - 8)]
		var b2: Vector3 = fwd[min(pts.size() - 1, i + 8)]
		var ang: float = abs(a2.angle_to(b2))
		corner.append(ang / max(1.0, dist[min(pts.size() - 1, i + 8)] - dist[max(0, i - 8)]) > 0.0040)

	# ---- materials ----
	var m_asph: SpatialMaterial = TrackGen.mat_tex(TrackGen.road_tex(), Vector3(1, 1.0 / 24.0, 1), 0.78, true, true)
	var m_sh: SpatialMaterial = TrackGen.mat_tex(TrackGen.ground_tex(21, 256, Color(0.20, 0.20, 0.205), Color(0.31, 0.31, 0.31), Color(0.36, 0.34, 0.30), 0.35, 0.16), Vector3(1, 1.0 / 6.0, 1), 0.9, true, true)
	var m_grass: SpatialMaterial = TrackGen.mat_tex(TrackGen.ground_tex(33, 256, Color(0.14, 0.27, 0.08), Color(0.34, 0.47, 0.16), Color(0.47, 0.46, 0.22), 0.6, 0.22, true), Vector3(1, 1.0 / 8.0, 1), 1.0, true, true)
	var m_gravel: SpatialMaterial = TrackGen.mat_tex(TrackGen.ground_tex(42, 256, Color(0.44, 0.42, 0.38), Color(0.72, 0.69, 0.62), Color(0.56, 0.50, 0.40), 0.5, 0.6), Vector3(1, 1.0 / 3.0, 1), 1.0, true, true)
	var m_kerb: SpatialMaterial = TrackGen.mat_tex(TrackGen.kerb_tex(), Vector3(1, 1.0 / 5.0, 1), 0.5, true, true)
	var m_line: SpatialMaterial = TrackGen.mat_color(Color(1, 1, 1), 0.65, 0.0, true)
	var m_wall: SpatialMaterial = TrackGen.mat_color(Color(1, 1, 1), 0.35, 0.55, true)
	var m_conc: SpatialMaterial = TrackGen.mat_color(Color(1, 1, 1), 0.9, 0.0, true)
	var m_prop: SpatialMaterial = TrackGen.mat_color(Color(1, 1, 1), 0.85, 0.0, true)
	var m_leaf: SpatialMaterial = TrackGen.mat_tex(TrackGen.leaf_tex(7), Vector3(1, 1, 1), 1.0, true, true)
	m_leaf.flags_transparent = true
	m_leaf.params_use_alpha_scissor = true
	m_leaf.params_alpha_scissor_threshold = 0.5
	var m_crowd: SpatialMaterial = TrackGen.mat_tex(TrackGen.crowd_tex(9), Vector3(1, 1.0 / 8.0, 1), 0.95, true, true)
	var m_sign: SpatialMaterial = TrackGen.mat_tex(load("res://tracks/procedural/tex/signs.png"), Vector3(1, 1, 1), 0.7, true, false)
	var m_skid: SpatialMaterial = TrackGen.mat_color(Color(1, 1, 1), 1.0, 0.0, true)
	m_skid.flags_transparent = true
	m_skid.params_depth_draw_mode = SpatialMaterial.DEPTH_DRAW_ALPHA_OPAQUE_PREPASS
	m_skid.render_priority = 1

	var b_asph: TrackGen.Buf = TrackGen.Buf.new()
	var b_sh: TrackGen.Buf = TrackGen.Buf.new()
	var b_grass: TrackGen.Buf = TrackGen.Buf.new()
	var b_gravel: TrackGen.Buf = TrackGen.Buf.new()
	var b_kerb: TrackGen.Buf = TrackGen.Buf.new()
	var b_line: TrackGen.Buf = TrackGen.Buf.new()
	var b_wall: TrackGen.Buf = TrackGen.Buf.new()
	var b_conc: TrackGen.Buf = TrackGen.Buf.new()
	var b_prop: TrackGen.Buf = TrackGen.Buf.new()
	var b_leaf: TrackGen.Buf = TrackGen.Buf.new()
	var b_crowd: TrackGen.Buf = TrackGen.Buf.new()
	var b_skid: TrackGen.Buf = TrackGen.Buf.new()
	var b_sign: TrackGen.Buf = TrackGen.Buf.new()
	var b_col: TrackGen.Buf = TrackGen.Buf.new()

	# ---- road surface ----
	TrackGen.strip(b_asph, pts, fwd, dist, i0, i1, 1.0, -ROAD_HALF, 0.0, ROAD_HALF, 0.0, Color(1, 1, 1), 1.0 / 12.0, 0.5, 0.07)
	var tyre_rows: Array = []
	for side in [-1.0, 1.0]:
		var s: int = i0
		while s < i1:
			var c: bool = corner[s]
			var e: int = s
			while e < i1 and corner[e] == c:
				e += 1
			if c:
				# raised kerb with a sloped profile, paved run-off, gravel trap
				TrackGen.strip(b_kerb, pts, fwd, dist, s, e, side, ROAD_HALF, 0.02, ROAD_HALF + 0.3, 0.07, Color(1, 1, 1), 0.0, 0.0, 0.05)
				TrackGen.strip(b_kerb, pts, fwd, dist, s, e, side, ROAD_HALF + 0.3, 0.07, ROAD_HALF + 1.25, 0.07, Color(1, 1, 1), 0.0, 0.0, 0.05)
				TrackGen.strip(b_kerb, pts, fwd, dist, s, e, side, ROAD_HALF + 1.25, 0.07, ROAD_HALF + 1.5, 0.0, Color(1, 1, 1), 0.0, 0.0, 0.05)
				TrackGen.strip(b_sh, pts, fwd, dist, s, e, side, ROAD_HALF + 1.5, 0.0, 8.6, 0.0, Color(1, 1, 1), 1.0 / 6.0, 0.0, 0.08)
				TrackGen.strip(b_gravel, pts, fwd, dist, s, e, side, 8.6, -0.04, BARRIER_LAT - 1.3, -0.14, Color(1, 1, 1), 1.0 / 3.0, 0.0, 0.1)
				TrackGen.strip(b_grass, pts, fwd, dist, s, e, side, BARRIER_LAT - 1.3, -0.14, BARRIER_LAT, -0.12, Color(1, 1, 1), 1.0 / 8.0, 0.0, 0.1)
				# which side is the outside of the turn?
				var ee: int = min(e - 1, s + 14)
				var cr: float = fwd[s].cross(fwd[ee]).y
				var outer: float = 1.0 if cr > 0.0 else -1.0
				if abs(cr) > 0.15 and outer == side:
					tyre_rows.append([s, e, side])
			else:
				TrackGen.strip(b_sh, pts, fwd, dist, s, e, side, ROAD_HALF, 0.0, 7.4, 0.0, Color(1, 1, 1), 1.0 / 6.0, 0.0, 0.08)
				TrackGen.strip(b_grass, pts, fwd, dist, s, e, side, 7.4, -0.02, BARRIER_LAT, -0.1, Color(1, 1, 1), 1.0 / 8.0, 0.0, 0.1)
			s = e
		TrackGen.strip(b_grass, pts, fwd, dist, i0, i1, side, BARRIER_LAT, -0.1, FAR, -2.4, Color(1, 1, 1), 1.0 / 8.0, 0.0, 0.14)
		b_col_wall(b_col, side, i0, i1)

	# ---- barriers: concrete wall on the pit side of the start straight, armco elsewhere ----
	var cw0: int = _idx(0.0)
	var cw1: int = _idx(430.0)
	for side2 in [-1.0, 1.0]:
		if side2 < 0.0:
			if cw0 > i0:
				_armco(b_wall, b_prop, side2, i0, cw0)
			_concrete(b_conc, side2, cw0, min(cw1, i1))
			if cw1 < i1:
				_armco(b_wall, b_prop, side2, cw1, i1)
		else:
			_armco(b_wall, b_prop, side2, i0, i1)

	# tyre walls on the outside of corners (visual; collision wall is pulled in to match)
	for tr in tyre_rows:
		var ts: int = tr[0]; var te: int = tr[1]; var tside: float = tr[2]
		TrackGen.wall_col(b_col, pts, fwd, ts, te, tside, BARRIER_LAT - 1.0, 0.0, 1.1)
		var last: float = -10.0
		for i in range(ts, te):
			if dist[i] - last < 0.95:
				continue
			last = dist[i]
			var rr: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * tside
			var base: Vector3 = pts[i] + rr * (BARRIER_LAT - 1.55) + Vector3(0, -0.13, 0)
			var white: bool = int(dist[i] / 8.0) % 3 == 0
			TrackGen.tyre_stack(b_prop, base, 0.56, 1.0, Color(0.09, 0.09, 0.1), Color(0.85, 0.85, 0.85) if white else Color(0.12, 0.12, 0.13))
			var base2: Vector3 = pts[i] + rr * (BARRIER_LAT - 0.8) + Vector3(0, -0.13, 0)
			TrackGen.tyre_stack(b_prop, base2, 0.56, 0.7, Color(0.09, 0.09, 0.1), Color(0.11, 0.11, 0.12))

	# ---- advertising boards behind the barrier on the straights ----
	var board_cols: Array = [Color(0.10, 0.20, 0.50), Color(0.88, 0.72, 0.10), Color(0.75, 0.10, 0.10), Color(0.92, 0.92, 0.9), Color(0.10, 0.10, 0.12), Color(0.10, 0.45, 0.28)]
	var lastb: float = -50.0
	var bn: int = 0
	for i in range(i0, i1):
		if dist[i] - lastb < 10.0 or corner[i]:
			continue
		lastb = dist[i]
		bn += 1
		var jend: int = i
		while jend < i1 and dist[jend] - dist[i] < 8.0 and not corner[jend]:
			jend += 1
		if jend - i < 1:
			continue
		for sd in [-1.0, 1.0]:
			if sd < 0.0 and dist[i] > 100.0 and dist[i] < 440.0:
				continue
			var rowi: int = (bn + (0 if sd < 0.0 else 2)) % 5
			var q0: Vector3 = pts[i] + Vector3(-fwd[i].z, 0, fwd[i].x) * sd * (BARRIER_LAT + 1.6)
			var q1: Vector3 = pts[jend] + Vector3(-fwd[jend].z, 0, fwd[jend].x) * sd * (BARRIER_LAT + 1.6)
			if sd > 0.0:
				TrackGen.board(b_sign, q1, q0, 0.55, 1.9, rowi, 6)
			else:
				TrackGen.board(b_sign, q0, q1, 0.55, 1.9, rowi, 6)
			var rr2: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * sd
			var bb: Basis = Basis(Vector3(-fwd[i].z, 0, fwd[i].x), Vector3.UP, -fwd[i])
			TrackGen.box(b_prop, pts[i] + rr2 * (BARRIER_LAT + 1.8) + Vector3(0, 0.6, 0), bb, Vector3(0.12, 1.3, 0.12), Color(0.2, 0.2, 0.22))
			TrackGen.box(b_prop, pts[jend] + Vector3(-fwd[jend].z, 0, fwd[jend].x) * sd * (BARRIER_LAT + 1.8) + Vector3(0, 0.6, 0), bb, Vector3(0.12, 1.3, 0.12), Color(0.2, 0.2, 0.22))

	# ---- skid marks into corners (braking), alpha faded ----
	var s2: int = i0 + 8
	while s2 < i1 - 2:
		if corner[s2] and not corner[s2 - 1]:
			var ee2: int = min(i1, s2 + 14)
			var cr2: float = fwd[s2].cross(fwd[ee2]).y
			var outer2: float = 1.0 if cr2 > 0.0 else -1.0
			for k in range(2):
				_skid(b_skid, s2 - 9, s2 + 1, outer2 * (2.3 + float(k) * 1.5), -outer2 * 0.9)
		s2 += 1

	# ---- grid boxes and start line ----
	var gd: Array = [6.0, 15.0, 24.0, 33.0]
	for gdv in gd:
		var pf: Array = _at(gdv)
		var gp: Vector3 = pf[0]; var gf: Vector3 = pf[1]
		var gr: Vector3 = Vector3(-gf.z, 0, gf.x)
		for lat in [-2.6, 2.6]:
			var c0: Vector3 = gp + gr * lat + gf * 1.2
			TrackGen.rect(b_line, c0 + gf * 2.6, gf, gr, 0.06, 1.0, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b_line, c0 - gf * 0.1 - gr * 1.0 * 0.0, gf, gr, 0.06, 0.45, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b_line, c0 + gr * 1.0 + gf * 1.2, gf, gr, 1.4, 0.06, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b_line, c0 - gr * 1.0 + gf * 1.2, gf, gr, 1.4, 0.06, 0.016, Color(0.93, 0.93, 0.9))
	var sl: Array = _at(44.0)
	var sp: Vector3 = sl[0]; var sf: Vector3 = sl[1]
	var sr: Vector3 = Vector3(-sf.z, 0, sf.x)
	for ci in range(24):
		for ro in range(2):
			var white2: bool = (ci + ro) % 2 == 0
			var cp: Vector3 = sp + sr * (-5.75 + 0.5 * float(ci)) + sf * (0.25 * (1.0 if ro == 0 else -1.0))
			TrackGen.rect(b_line, cp, sf, sr, 0.25, 0.25, 0.018, Color(0.93, 0.93, 0.91) if white2 else Color(0.05, 0.05, 0.06))

	# ---- trees and scrub (foliage cards) ----
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	var last_tree: float = -100.0
	for i in range(i0, i1):
		if dist[i] - last_tree < 6.0:
			continue
		last_tree = dist[i]
		for side3 in [-1.0, 1.0]:
			if rng.randf() < 0.35:
				continue
			var rr3: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * side3
			var lat3: float = 19.0 + rng.randf() * rng.randf() * 55.0
			if side3 < 0.0 and dist[i] > 90.0 and dist[i] < 450.0 and lat3 < 46.0:
				continue  # grandstand and pit zone
			if side3 > 0.0 and dist[i] > 30.0 and dist[i] < 340.0 and lat3 < 36.0:
				continue
			var gh: float = -0.1 + (lat3 - BARRIER_LAT) / (FAR - BARRIER_LAT) * (-2.3)
			var pos3: Vector3 = pts[i] + rr3 * lat3 + Vector3(0, gh - 0.05, 0)
			TrackGen.tree(b_prop, b_leaf, pos3, 0.9 + rng.randf() * 0.7, rng, rng.randf() < 0.3)
		# low scrub near the fence
		if rng.randf() < 0.4:
			var sdb: float = 1.0 if rng.randf() < 0.5 else -1.0
			var rrb: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * sdb
			var latb: float = 15.0 + rng.randf() * 4.0
			var posb: Vector3 = pts[i] + rrb * latb + Vector3(0, -0.2, 0)
			if not (sdb < 0.0 and dist[i] > 90.0 and dist[i] < 450.0):
				TrackGen.tree(b_prop, b_leaf, posb, 0.28 + rng.randf() * 0.2, rng, false)

	# ---- grandstand (left of the start straight): rake with crowd, concrete fascia, roof, columns ----
	var g0: int = _idx(110.0)
	var g1: int = _idx(340.0)
	TrackGen.strip(b_crowd, pts, fwd, dist, g0, g1, -1.0, 19.0, 0.8, 34.0, 8.2, Color(1, 1, 1), -1.0 / 9.6, 1.0)
	TrackGen.strip(b_conc, pts, fwd, dist, g0, g1, -1.0, 18.2, 0.0, 18.2, 1.3, Color(0.70, 0.70, 0.68))
	TrackGen.strip(b_conc, pts, fwd, dist, g0, g1, -1.0, 18.2, 1.3, 19.0, 1.3, Color(0.78, 0.78, 0.76))
	TrackGen.strip(b_conc, pts, fwd, dist, g0, g1, -1.0, 34.0, 0.0, 34.0, 12.0, Color(0.30, 0.31, 0.33))
	var gs0: Vector3 = pts[_idx(150.0)] + Vector3(-fwd[_idx(150.0)].z, 0, fwd[_idx(150.0)].x) * -18.15
	var gs1: Vector3 = pts[_idx(250.0)] + Vector3(-fwd[_idx(250.0)].z, 0, fwd[_idx(250.0)].x) * -18.15
	TrackGen.board(b_sign, gs1, gs0, 0.2, 1.25, 5, 6)
	TrackGen.strip(b_conc, pts, fwd, dist, g0, g1, -1.0, 17.0, 11.0, 36.0, 12.6, Color(0.80, 0.81, 0.83))
	TrackGen.strip(b_conc, pts, fwd, dist, g0, g1, -1.0, 17.0, 10.5, 17.0, 11.0, Color(0.85, 0.86, 0.88))
	var lastc: float = -100.0
	for i in range(g0, g1):
		if dist[i] - lastc < 19.0:
			continue
		lastc = dist[i]
		var rc: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x) * -1.0
		var bc: Basis = Basis(-rc, Vector3.UP, -fwd[i])
		for latc in [18.0, 34.5]:
			TrackGen.box(b_prop, pts[i] + rc * latc + Vector3(0, 6.0, 0), bc, Vector3(0.45, 12.0, 0.45), Color(0.25, 0.27, 0.30))
		TrackGen.box(b_prop, pts[i] + rc * 26.0 + Vector3(0, 11.2, 0), bc, Vector3(20.0, 0.35, 0.35), Color(0.22, 0.24, 0.27))
		# end wall at each bay for a layered look: stair blocks
		TrackGen.box(b_prop, pts[i] + rc * 26.0 + Vector3(0, 4.5, 0), bc, Vector3(15.0, 0.1, 0.15), Color(0.6, 0.6, 0.6))

	# ---- pit building (right of the start straight) ----
	var p0: int = _idx(30.0)
	var p1: int = _idx(340.0)
	TrackGen.strip(b_conc, pts, fwd, dist, p0, p1, 1.0, 24.0, 0.0, 24.0, 3.2, Color(0.88, 0.88, 0.86))
	TrackGen.strip(b_conc, pts, fwd, dist, p0, p1, 1.0, 24.0, 3.2, 24.0, 4.6, Color(0.12, 0.17, 0.25))
	TrackGen.strip(b_conc, pts, fwd, dist, p0, p1, 1.0, 24.0, 4.6, 24.0, 6.4, Color(0.88, 0.88, 0.86))
	TrackGen.strip(b_conc, pts, fwd, dist, p0, p1, 1.0, 23.4, 6.4, 33.0, 6.7, Color(0.55, 0.57, 0.6))
	TrackGen.strip(b_conc, pts, fwd, dist, p0, p1, 1.0, 23.4, 6.0, 23.4, 6.4, Color(0.8, 0.12, 0.1))
	for pd in [70.0, 170.0, 270.0]:
		var pi: int = _idx(pd)
		var pj: int = _idx(pd + 40.0)
		var w0: Vector3 = pts[pi] + Vector3(-fwd[pi].z, 0, fwd[pi].x) * 23.95
		var w1: Vector3 = pts[pj] + Vector3(-fwd[pj].z, 0, fwd[pj].x) * 23.95
		TrackGen.board(b_sign, w1, w0, 4.7, 6.3, int(pd / 100.0) % 5, 6)
	var lastw: float = -100.0
	for i in range(p0, p1):
		if dist[i] - lastw < 9.0:
			continue
		lastw = dist[i]
		var rw: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x)
		var bw: Basis = Basis(rw, Vector3.UP, -fwd[i])
		TrackGen.box(b_prop, pts[i] + rw * 23.9 + Vector3(0, 3.9, 0), bw, Vector3(0.12, 1.4, 0.45), Color(0.75, 0.78, 0.82))
		TrackGen.box(b_prop, pts[i] + rw * 22.0 + Vector3(0, 3.0, 0), bw, Vector3(0.3, 6.0, 0.3), Color(0.8, 0.8, 0.82))

	# ---- start gantry at d = 44 ----
	var gp2: Array = _at(44.0)
	var gpos: Vector3 = gp2[0]; var gfw: Vector3 = gp2[1]
	var rg: Vector3 = Vector3(-gfw.z, 0, gfw.x)
	var bg: Basis = Basis(rg, Vector3.UP, -gfw)
	for sd2 in [-1.0, 1.0]:
		TrackGen.box(b_prop, gpos + rg * sd2 * 8.0 + Vector3(0, 3.6, 0), bg, Vector3(0.7, 7.2, 0.7), Color(0.78, 0.8, 0.84))
	TrackGen.box(b_prop, gpos + Vector3(0, 7.0, 0), bg, Vector3(17.2, 1.5, 0.6), Color(0.85, 0.86, 0.9))
	TrackGen.box(b_prop, gpos + Vector3(0, 7.0, 0) - gfw * 0.33, bg, Vector3(16.0, 1.0, 0.06), Color(0.10, 0.20, 0.50))
	TrackGen.box(b_prop, gpos + Vector3(0, 6.1, 0) - gfw * 0.2, bg, Vector3(9.0, 0.25, 0.3), Color(0.15, 0.15, 0.17))

	# ---- marshal posts ----
	var next_post: float = 120.0
	for i in range(i0, i1):
		if dist[i] >= next_post:
			next_post += 230.0
			var rp: Vector3 = Vector3(-fwd[i].z, 0, fwd[i].x)
			var bp: Basis = Basis(rp, Vector3.UP, -fwd[i])
			var sd3: float = 1.0 if int(next_post / 230.0) % 2 == 0 else -1.0
			var pp: Vector3 = pts[i] + rp * sd3 * (BARRIER_LAT + 3.5) + Vector3(0, -0.2, 0)
			TrackGen.box(b_prop, pp + Vector3(0, 1.3, 0), bp, Vector3(2.4, 2.6, 2.2), Color(0.92, 0.92, 0.9))
			TrackGen.box(b_prop, pp + Vector3(0, 2.0, 0), bp, Vector3(2.5, 0.7, 2.3), Color(0.10, 0.18, 0.30))
			TrackGen.box(b_prop, pp + Vector3(0, 2.75, 0), bp, Vector3(3.0, 0.2, 2.8), Color(0.8, 0.12, 0.1))

	# ---- assemble ----
	var root: Spatial = Spatial.new()
	root.name = "ProcGeometry"
	add_child(root)
	var faces: PoolVector3Array = PoolVector3Array()
	var tris: int = 0
	for pair in [[b_asph, m_asph, true], [b_sh, m_sh, true], [b_grass, m_grass, true], [b_gravel, m_gravel, true], [b_kerb, m_kerb, true], [b_line, m_line, false], [b_wall, m_wall, false], [b_conc, m_conc, false], [b_prop, m_prop, false], [b_leaf, m_leaf, false], [b_crowd, m_crowd, false], [b_skid, m_skid, false], [b_sign, m_sign, false]]:
		var bf: TrackGen.Buf = pair[0]
		if bf.v.size() == 0:
			continue
		var mi: MeshInstance = bf.mesh(pair[1])
		if pair[1] == m_skid or pair[1] == m_line or pair[1] == m_leaf:
			mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		tris += bf.v.size() / 3
		if pair[2]:
			faces.append_array(bf.v)
	faces.append_array(b_col.v)
	var sb: StaticBody = StaticBody.new()
	sb.name = "TrackCollision"
	var cs: CollisionShape = CollisionShape.new()
	var shape: ConcavePolygonShape = ConcavePolygonShape.new()
	shape.set_faces(faces)
	shape.set("backface_collision", true)
	cs.shape = shape
	sb.add_child(cs)
	add_child(sb)
	print("[ProcJarama] d=", d_start, "..", d_end, " lap_len=", total, " tris=", tris, " collision_tris=", faces.size() / 3)

func b_col_wall(buf: TrackGen.Buf, side: float, i0: int, i1: int) -> void:
	TrackGen.wall_col(buf, _pts, _fwd, i0, i1, side, BARRIER_LAT, -0.3, 1.2)

func _armco(rail: TrackGen.Buf, prop: TrackGen.Buf, side: float, ia: int, ib: int) -> void:
	if ib <= ia:
		return
	var L: Color = Color(0.74, 0.76, 0.78)
	var D: Color = Color(0.50, 0.52, 0.55)
	# corrugated W-beam: light, dark ridge, light, plus a rolled top edge
	TrackGen.strip(rail, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.42, BARRIER_LAT, 0.55, L)
	TrackGen.strip(rail, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.55, BARRIER_LAT + 0.07, 0.62, D)
	TrackGen.strip(rail, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT + 0.07, 0.62, BARRIER_LAT, 0.69, D)
	TrackGen.strip(rail, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.69, BARRIER_LAT, 0.82, L)
	TrackGen.strip(rail, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.82, BARRIER_LAT + 0.1, 0.84, D)
	var step: int = 1
	for i in range(ia, ib, step):
		var rr: Vector3 = Vector3(-_fwd[i].z, 0, _fwd[i].x) * side
		var bb: Basis = Basis(Vector3(-_fwd[i].z, 0, _fwd[i].x), Vector3.UP, -_fwd[i])
		TrackGen.box(prop, _pts[i] + rr * (BARRIER_LAT + 0.2) + Vector3(0, 0.38, 0), bb, Vector3(0.1, 0.82, 0.1), Color(0.35, 0.36, 0.38))

func _concrete(buf: TrackGen.Buf, side: float, ia: int, ib: int) -> void:
	if ib <= ia:
		return
	var W: Color = Color(0.86, 0.86, 0.84)
	TrackGen.strip(buf, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, -0.1, BARRIER_LAT, 0.4, Color(0.55, 0.55, 0.55))
	TrackGen.strip(buf, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.4, BARRIER_LAT, 0.95, W)
	TrackGen.strip(buf, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.95, BARRIER_LAT + 0.3, 1.0, Color(0.72, 0.72, 0.7))
	TrackGen.strip(buf, _pts, _fwd, _dist, ia, ib, side, BARRIER_LAT, 0.62, BARRIER_LAT, 0.74, Color(0.78, 0.1, 0.08))

func _skid(buf: TrackGen.Buf, ia: int, ib: int, lat0: float, drift: float) -> void:
	var n: int = ib - ia
	for k in range(n):
		var i: int = ia + k
		var t0: float = float(k) / float(n); var t1: float = float(k + 1) / float(n)
		var l0: float = lat0 + drift * t0 + sin(float(k) * 0.9 + lat0) * 0.12; var l1: float = lat0 + drift * t1 + sin(float(k + 1) * 0.9 + lat0) * 0.12
		var r0: Vector3 = Vector3(-_fwd[i].z, 0, _fwd[i].x); var r1: Vector3 = Vector3(-_fwd[i + 1].z, 0, _fwd[i + 1].x)
		var a0: Vector3 = _pts[i] + r0 * (l0 - 0.17) + Vector3(0, 0.02, 0)
		var b0: Vector3 = _pts[i] + r0 * (l0 + 0.17) + Vector3(0, 0.02, 0)
		var a1: Vector3 = _pts[i + 1] + r1 * (l1 - 0.17) + Vector3(0, 0.02, 0)
		var b1: Vector3 = _pts[i + 1] + r1 * (l1 + 0.17) + Vector3(0, 0.02, 0)
		var al0: float = sin(PI * t0) * 0.26 * (0.55 + 0.45 * TrackGen.hash1(i, 3))
		var al1: float = sin(PI * t1) * 0.26 * (0.55 + 0.45 * TrackGen.hash1(i + 1, 3))
		var c0: Color = Color(0.05, 0.05, 0.05, al0); var c1: Color = Color(0.05, 0.05, 0.05, al1)
		var z: Vector2 = Vector2()
		if (b0 - a0).cross(a1 - a0).y > 0.0:
			buf.tri_c(a0, b0, a1, z, z, z, c0, c0, c1)
			buf.tri_c(b0, b1, a1, z, z, z, c0, c1, c1)
		else:
			buf.tri_c(a0, a1, b0, z, z, z, c0, c1, c0)
			buf.tri_c(b0, a1, b1, z, z, z, c0, c1, c1)
