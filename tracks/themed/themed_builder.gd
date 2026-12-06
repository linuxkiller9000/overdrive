class_name ThemedBuilder
extends Spatial

# Realistic version of the five themed circuits (coastal, desert, snowy, rainy, docks). The
# layout is the same closed loop the neon versions use (same 11 control points, smoothed),
# so lap lengths, AI and checkpoints stay. Everything is generated: ground strips with a
# per-theme lateral profile, barriers, vegetation and props, merged into one mesh per
# material. Collision comes from the same ground triangles. GLES2 safe.
# Same interface as NeonDistrictBuilder: racing_path, checkpoints, grid_transforms.

export(String) var theme: String = "coastal"
var look: TrackLook

var racing_path: Path
var checkpoints: Array = []
var grid_transforms: Array = []

const ROAD_HALF: float = 7.5
const BARRIER: float = 13.0
const STEP: float = 4.0
const CTRL: Array = [
	Vector3(0, 0, 0), Vector3(0, 0, -260), Vector3(120, 0, -480), Vector3(360, 0, -540),
	Vector3(560, 0, -400), Vector3(620, 0, -140), Vector3(520, 0, 140), Vector3(410, 0, 210),
	Vector3(280, 0, 110), Vector3(110, 0, 220), Vector3(0, 0, 140)
]
const CircuitSkyScript = preload("res://tracks/circuit_sky.gd")

var _pts: Array = []
var _fwd: Array = []
var _dist: Array = []
var _n: int = 0
var _len: float = 0.0
var _noise_k: int = 8
var _inner: float = 1.0     # side (+1/-1) that faces the inside of the loop
var _P: Dictionary = {}     # side -> profile {pts, amp, l0, l1}
var _M: Dictionary = {}     # material key -> Material
var _B: Dictionary = {}     # material key -> TrackGen.Buf
var _col: TrackGen.Buf = TrackGen.Buf.new()
var _corner: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _prng: RandomNumberGenerator = RandomNumberGenerator.new()  # puddles only, keeps _rng sequence stable
var _cfg: Dictionary = {}

func _init() -> void:
	add_to_group("track_look")

func _ready() -> void:
	add_to_group("surface_" + theme)
	_rng.seed = 90210
	_prng.seed = 5150
	_cfg = _theme_cfg()
	look = _cfg["look"]
	_apply_look()
	var dl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	add_child(CircuitSkyScript.create(look, dl))
	_build_path()
	_make_mats()
	_build_ground()
	_build_props()
	_assemble()
	if theme == "rainy" or theme == "docks":
		_rain_fx()
		_rain_overlay_fx()
	if theme == "snowy":
		_snow_fx()
	if theme == "desert" and _dust_enabled:
		_dust_fx()

# ---------------------------------------------------------------------------
# themes
# ---------------------------------------------------------------------------
func _theme_cfg() -> Dictionary:
	var l: TrackLook = TrackLook.by_name(theme + "_real")
	if theme == "desert":
		return {"look": l, "sun_az": -40.0, "sun_el": 48.0}
	if theme == "snowy":
		return {"look": l, "sun_az": -50.0, "sun_el": 30.0}
	if theme == "rainy":
		return {"look": l, "sun_az": -55.0, "sun_el": 55.0}
	if theme == "docks":
		return {"look": l, "sun_az": -35.0, "sun_el": 42.0}
	return {"look": l, "sun_az": -75.0, "sun_el": 16.0}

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
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = look.exposure
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.08
	var dl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	if dl != null:
		dl.light_color = look.sun_color
		dl.light_energy = look.sun_energy
		dl.rotation_degrees = Vector3(-float(_cfg["sun_el"]), float(_cfg["sun_az"]), 0.0)
		dl.shadow_enabled = not ("--noshadow" in OS.get_cmdline_args())
		dl.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
		dl.directional_shadow_max_distance = 130.0
		dl.shadow_bias = 0.08
		dl.shadow_color = Color(0.40, 0.37, 0.42, 1.0)

# ---------------------------------------------------------------------------
# path
# ---------------------------------------------------------------------------
func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

func _build_path() -> void:
	var fine: Array = []
	var m: int = CTRL.size()
	for k in range(m):
		var p0: Vector3 = CTRL[(k + m - 1) % m]
		var p1: Vector3 = CTRL[k]
		var p2: Vector3 = CTRL[(k + 1) % m]
		var p3: Vector3 = CTRL[(k + 2) % m]
		var segs: int = int(max(8.0, p1.distance_to(p2) / 2.0))
		for s in range(segs):
			fine.append(_cr(p0, p1, p2, p3, float(s) / float(segs)))
	fine.append(fine[0])
	# resample by arc length every STEP metres
	var acc: Array = [0.0]
	for i in range(1, fine.size()):
		acc.append(acc[i - 1] + fine[i].distance_to(fine[i - 1]))
	var total: float = acc[acc.size() - 1]
	var cnt: int = int(round(total / STEP))
	var step: float = total / float(cnt)
	var j: int = 0
	for k in range(cnt + 1):
		var d: float = step * float(k)
		while j < acc.size() - 2 and acc[j + 1] < d:
			j += 1
		var t: float = (d - acc[j]) / max(0.0001, acc[j + 1] - acc[j])
		_pts.append(fine[j].linear_interpolate(fine[j + 1], clamp(t, 0.0, 1.0)))
		_dist.append(d)
	_pts[_pts.size() - 1] = _pts[0]
	_n = _pts.size()
	_len = total
	_noise_k = int(max(4, round(total / 55.0)))
	for i in range(_n):
		var a: Vector3 = _pts[(i + _n - 3) % (_n - 1)] if i < 3 else _pts[i - 3]
		var b: Vector3 = _pts[(i + 3) % (_n - 1)] if i > _n - 4 else _pts[i + 3]
		_fwd.append(Vector3(b.x - a.x, 0, b.z - a.z).normalized())
	# which side is the inside of the loop
	var cen: Vector3 = Vector3()
	for i in range(_n - 1):
		cen += _pts[i]
	cen /= float(_n - 1)
	var votes: float = 0.0
	for i in range(0, _n - 1, 2):
		var r: Vector3 = Vector3(-_fwd[i].z, 0, _fwd[i].x)
		votes += 1.0 if r.dot(cen - _pts[i]) > 0.0 else -1.0
	_inner = 1.0 if votes > 0.0 else -1.0
	for i in range(_n):
		var a2: Vector3 = _fwd[max(0, i - 3)]
		var b2: Vector3 = _fwd[min(_n - 1, i + 3)]
		var ang: float = abs(a2.angle_to(b2))
		_corner.append(ang / max(1.0, _dist[min(_n - 1, i + 3)] - _dist[max(0, i - 3)]) > 0.0040)

	racing_path = Path.new()
	racing_path.name = "RacingLine"
	var curve: Curve3D = Curve3D.new()
	for i in range(0, _n - 1, 2):
		curve.add_point(_pts[i])
	curve.add_point(_pts[0])
	racing_path.curve = curve
	add_child(racing_path)
	var tl: float = curve.get_baked_length()
	var n_cp: int = int(max(8, round(tl / 160.0)))
	for k in range(n_cp):
		var d2: float = tl * float(k) / float(n_cp)
		var pos: Vector3 = curve.interpolate_baked(d2)
		var ahead: Vector3 = curve.interpolate_baked(fmod(d2 + 4.0, tl))
		checkpoints.append({"index": k, "position": pos, "forward": (ahead - pos).normalized(), "distance": d2})
	for slot in range(8):
		var row: int = slot / 2
		var cc: int = slot % 2
		var dd: float = fmod(6.0 + row * 9.0, tl)
		var pos2: Vector3 = curve.interpolate_baked(dd)
		var ahead2: Vector3 = curve.interpolate_baked(fmod(dd + 4.0, tl))
		var b: Basis = Utils.basis_looking_at((ahead2 - pos2).normalized())
		var lateral: float = -2.6 if cc == 0 else 2.6
		grid_transforms.append(Transform(b, pos2 + b.x * lateral + Vector3(0, 0.45, 0)))

# ---------------------------------------------------------------------------
# materials and buffers
# ---------------------------------------------------------------------------
func _buf(key: String) -> TrackGen.Buf:
	if not _B.has(key):
		_B[key] = TrackGen.Buf.new()
	return _B[key]

func _ground_mat(seed_i: int, lo: Color, hi: Color, dry: Color, dry_amt: float, grain: float, scale_m: float, rough: float, streak: bool = false) -> SpatialMaterial:
	return TrackGen.mat_tex(TrackGen.ground_tex(seed_i, 256, lo, hi, dry, dry_amt, grain, streak), Vector3(1, 1.0 / scale_m, 1), rough, true, true)

func _make_mats() -> void:
	_M["asph"] = TrackGen.mat_tex(TrackGen.road_tex(), Vector3(1, 1.0 / 30.0, 1), 0.78, true, true)
	_M["sh"] = _ground_mat(21, Color(0.20, 0.20, 0.205), Color(0.31, 0.31, 0.31), Color(0.36, 0.34, 0.30), 0.35, 0.16, 6.0, 0.9)
	_M["kerb"] = TrackGen.mat_tex(TrackGen.kerb_tex(), Vector3(1, 1.0 / 5.0, 1), 0.5, true, true)
	_M["line"] = TrackGen.mat_color(Color(1, 1, 1), 0.65, 0.0, true)
	_M["wall"] = TrackGen.mat_color(Color(1, 1, 1), 0.35, 0.55, true)
	_M["conc"] = TrackGen.mat_color(Color(1, 1, 1), 0.9, 0.0, true)
	_M["prop"] = TrackGen.mat_color(Color(1, 1, 1), 0.85, 0.0, true)
	var leaf: SpatialMaterial = TrackGen.mat_tex(TrackGen.leaf_tex(7), Vector3(1, 1, 1), 1.0, true, true)
	leaf.flags_transparent = true
	leaf.params_use_alpha_scissor = true
	leaf.params_alpha_scissor_threshold = 0.5
	leaf.emission_enabled = true
	leaf.emission = Color(0.10, 0.14, 0.05)
	leaf.emission_energy = 1.0
	_M["leaf"] = leaf
	_theme_mats()

func _theme_mats() -> void:
	if theme == "docks":
		# wet concrete apron under everything, damp dark asphalt, sodium mast lamps, harbour water
		_M["asph"] = TrackGen.mat_tex(TrackGen.road_tex(), Vector3(1, 1.0 / 30.0, 1), 0.38, true, true)
		_M["apron"] = _ground_mat(101, Color(0.28, 0.28, 0.28), Color(0.40, 0.40, 0.39), Color(0.36, 0.34, 0.31), 0.4, 0.12, 9.0, 0.42)
		_M["ckerb"] = TrackGen.mat_color(Color(0.60, 0.60, 0.59), 0.7, 0.0, true)
		var dpud: SpatialMaterial = SpatialMaterial.new()
		# damp patches, not white smears: the bright centred vertex colour plus emission used
		# to blow out against the grey tarmac and read as an artifact at racing speed
		dpud.albedo_color = Color(0.52, 0.54, 0.57)
		dpud.vertex_color_use_as_albedo = true
		dpud.flags_transparent = true
		dpud.roughness = 0.1
		dpud.emission_enabled = true
		dpud.emission = Color(0.18, 0.20, 0.22)
		dpud.emission_energy = 0.12
		dpud.params_cull_mode = SpatialMaterial.CULL_DISABLED
		_M["pud"] = dpud
		var dlamp: SpatialMaterial = SpatialMaterial.new()
		dlamp.albedo_color = Color(0.9, 0.8, 0.6)
		dlamp.emission_enabled = true
		dlamp.emission = Color(1.0, 0.78, 0.45)
		dlamp.emission_energy = 2.0
		_M["lamp"] = dlamp
		var dw: ShaderMaterial = ShaderMaterial.new()
		var dsh: Shader = Shader.new()
		dsh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform vec4 deep : hint_color;\nuniform vec4 shallow : hint_color;\nuniform vec4 haze : hint_color;\nuniform vec4 haze_top : hint_color;\nuniform float haze_scale = 1.35;\nvarying vec3 wpos;\nvarying vec3 cpos;\nvoid vertex() {\n\twpos = (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\tcpos = CAMERA_MATRIX[3].xyz;\n}\nvoid fragment() {\n\tfloat d = length(wpos - cpos);\n\tvec3 c = mix(deep.rgb, shallow.rgb, smoothstep(30.0, 400.0, d));\n\tfloat h = clamp((1.0 - exp(-d / 380.0)) * haze_scale, 0.0, 1.0);\n\tc = mix(c, mix(haze.rgb, haze_top.rgb, h), h);\n\tALBEDO = c;\n}\n"
		dw.shader = dsh
		dw.set_shader_param("deep", Color(0.07, 0.11, 0.13))
		dw.set_shader_param("shallow", Color(0.17, 0.24, 0.27))
		dw.set_shader_param("haze", look.fog_color)
		dw.set_shader_param("haze_top", look.fog_color.linear_interpolate(look.sky_horizon, 0.5))
		_M["floor"] = dw
		return
	if theme == "rainy":
		# wet asphalt: same road texture, darker and glossy enough to catch the sky
		# Soaked asphalt: a low-roughness, high-specular surface so the masts and the sky smear along
		# the road instead of sitting on a matte slab. Material values only, no new draw call.
		_M["asph"] = TrackGen.mat_tex(TrackGen.road_tex(), Vector3(1, 1.0 / 30.0, 1), 0.12, true, true)
		var wasph: SpatialMaterial = _M["asph"]
		wasph.metallic_specular = 0.85
		wasph.albedo_color = Color(0.60, 0.64, 0.70)
		_M["verge"] = _ground_mat(61, Color(0.34, 0.34, 0.35), Color(0.50, 0.50, 0.50), Color(0.42, 0.41, 0.39), 0.4, 0.15, 3.0, 0.5)
		_M["city"] = _ground_mat(62, Color(0.15, 0.15, 0.16), Color(0.25, 0.25, 0.26), Color(0.21, 0.20, 0.19), 0.4, 0.2, 8.0, 0.6)
		_M["ckerb"] = TrackGen.mat_color(Color(0.55, 0.55, 0.56), 0.7, 0.0, true)
		# standing water: soft-edged blobs. Per-vertex alpha fades the rim into the
		# asphalt; the bright centre plus a little emission fakes the grazing-angle sky
		# reflection that makes real puddles read from the driver's seat.
		var pud: SpatialMaterial = SpatialMaterial.new()
		pud.albedo_color = Color(1, 1, 1)
		pud.vertex_color_use_as_albedo = true
		pud.flags_transparent = true
		pud.roughness = 0.06
		pud.emission_enabled = true
		pud.emission = Color(0.24, 0.29, 0.36)
		pud.emission_energy = 0.9
		pud.params_cull_mode = SpatialMaterial.CULL_DISABLED
		_M["pud"] = pud
		var fl: SpatialMaterial = SpatialMaterial.new()
		fl.albedo_color = Color(0.19, 0.20, 0.22)
		fl.roughness = 1.0
		_M["floor"] = fl
		# lit windows: warm office light, self lit so towers read through the rain haze
		var win: SpatialMaterial = SpatialMaterial.new()
		win.albedo_color = Color(0.55, 0.42, 0.22)
		win.emission_enabled = true
		win.emission = Color(1.0, 0.72, 0.38)
		win.emission_energy = 1.4
		win.roughness = 0.9
		_M["win"] = win
		# street lamp heads: cold white
		var lamp: SpatialMaterial = SpatialMaterial.new()
		lamp.albedo_color = Color(0.8, 0.85, 0.9)
		lamp.emission_enabled = true
		lamp.emission = Color(0.82, 0.88, 1.0)
		lamp.emission_energy = 2.0
		_M["lamp"] = lamp
		return
	if theme == "snowy":
		# snow that keeps a tonal range: the old 0.80-0.96 albedo range went to flat white from the
		# chase camera, so the near snowfield had no shape at all. Deeper shadow side, more grain.
		_M["snow"] = _ground_mat(91, Color(0.60, 0.65, 0.73), Color(0.88, 0.91, 0.97), Color(0.72, 0.76, 0.84), 0.45, 0.16, 8.0, 0.95)
		_M["verge"] = _ground_mat(92, Color(0.48, 0.48, 0.48), Color(0.70, 0.70, 0.70), Color(0.58, 0.55, 0.50), 0.5, 0.2, 5.0, 0.9)
		_M["rock"] = _ground_mat(93, Color(0.30, 0.31, 0.33), Color(0.52, 0.53, 0.55), Color(0.42, 0.40, 0.38), 0.5, 0.3, 12.0, 0.95, true)
		var fl2: SpatialMaterial = SpatialMaterial.new()
		fl2.albedo_color = Color(0.86, 0.89, 0.94)
		fl2.roughness = 1.0
		_M["floor"] = fl2
		return
	if theme == "desert":
		_M["dune"] = _ground_mat(81, Color(0.38, 0.29, 0.20), Color(0.56, 0.44, 0.31), Color(0.47, 0.36, 0.25), 0.5, 0.18, 9.0, 1.0, true)
		_M["sand"] = _ground_mat(82, Color(0.40, 0.29, 0.18), Color(0.64, 0.50, 0.34), Color(0.52, 0.38, 0.24), 0.65, 0.22, 7.0, 1.0, true)
		_M["verge"] = _ground_mat(83, Color(0.40, 0.31, 0.21), Color(0.57, 0.46, 0.32), Color(0.48, 0.38, 0.26), 0.4, 0.28, 6.0, 1.0)
		_M["rock"] = _ground_mat(84, Color(0.40, 0.22, 0.15), Color(0.64, 0.38, 0.26), Color(0.52, 0.30, 0.20), 0.6, 0.30, 12.0, 0.95, true)
		_M["mesa"] = _ground_mat(85, Color(0.46, 0.33, 0.22), Color(0.66, 0.50, 0.35), Color(0.56, 0.42, 0.28), 0.5, 0.2, 14.0, 1.0)
		var fl: SpatialMaterial = SpatialMaterial.new()
		fl.albedo_color = Color(0.66, 0.50, 0.32)
		fl.roughness = 1.0
		_M["floor"] = fl
		return
	# coastal
	_M["verge"] = _ground_mat(71, Color(0.36, 0.38, 0.17), Color(0.56, 0.54, 0.28), Color(0.66, 0.58, 0.36), 0.5, 0.2, 8.0, 1.0, true)
	_M["grass"] = _ground_mat(72, Color(0.22, 0.34, 0.12), Color(0.42, 0.50, 0.20), Color(0.58, 0.52, 0.28), 0.45, 0.22, 9.0, 1.0, true)
	_M["hill"] = _ground_mat(73, Color(0.30, 0.36, 0.16), Color(0.52, 0.52, 0.26), Color(0.64, 0.54, 0.34), 0.6, 0.25, 14.0, 1.0, true)
	_M["rock"] = _ground_mat(74, Color(0.40, 0.33, 0.27), Color(0.68, 0.58, 0.46), Color(0.52, 0.42, 0.33), 0.5, 0.3, 7.0, 0.95)
	_M["sand"] = _ground_mat(75, Color(0.70, 0.62, 0.48), Color(0.88, 0.80, 0.64), Color(0.80, 0.72, 0.58), 0.3, 0.14, 6.0, 0.95)
	var w: ShaderMaterial = ShaderMaterial.new()
	var sh: Shader = Shader.new()
	# unshaded: fog in GLES2 is per vertex and a 6 km quad has 4 of them, so the haze is mixed
	# here per fragment instead. The distance must be to the camera, not to the quad's own origin:
	# the quad is fixed in the world, so object space distance made the haze a static blob that was
	# still only ~74% mixed where the sky dome cuts the water off, leaving a teal strip at the horizon.
	# The haze now completes at the look's fog_end (600 m on coastal), and its far colour is halfway
	# to the sky horizon colour, which is what the dome shows just above the water edge.
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform vec4 deep : hint_color;\nuniform vec4 shallow : hint_color;\nuniform vec4 haze : hint_color;\nuniform vec4 haze_top : hint_color;\nuniform vec4 sun_color : hint_color;\nuniform vec3 sun_dir = vec3(0.3, 0.4, 0.8);\nuniform float haze_scale = 1.35;\nuniform vec4 glint_col : hint_color;\nuniform float glitter = 1.0;\nvarying vec3 wpos;\nvarying vec3 cpos;\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\nfloat vnoise(vec2 p) {\n\tvec2 i = floor(p);\n\tvec2 f = fract(p);\n\tf = f * f * (3.0 - 2.0 * f);\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);\n}\nvoid vertex() {\n\twpos = (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\tcpos = CAMERA_MATRIX[3].xyz;\n}\nvoid fragment() {\n\tfloat d = length(wpos - cpos);\n\tvec3 c = mix(deep.rgb, shallow.rgb, smoothstep(40.0, 500.0, d));\n\tfloat h = clamp((1.0 - exp(-d / 420.0)) * haze_scale, 0.0, 1.0);\n\tc = mix(c, mix(haze.rgb, haze_top.rgb, h), h);\n\tvec3 vd = normalize(wpos - cpos);\n\tvec3 rd = reflect(vd, vec3(0.0, 1.0, 0.0));\n\tvec3 sd = normalize(sun_dir);\n\tfloat fres = pow(1.0 - abs(vd.y), 3.0);\n\tfloat lobe = pow(max(dot(normalize(vec3(rd.x, 0.0, rd.z)), normalize(vec3(sd.x, 0.0, sd.z))), 0.0), 3.0);\n\tfloat g = pow(max(dot(rd, sd), 0.0), 20.0);\n\tfloat cell = 0.6 + d * 0.022;\n\tfloat n = vnoise(wpos.xz / cell + vec2(TIME * 0.07, TIME * 0.11));\n\tfloat sp = smoothstep(0.50, 0.90, n);\n\tc += glint_col.rgb * (fres * (0.14 + lobe * 0.55 + g * 1.5) * sp);\n\tALBEDO = c;\n}"
	w.shader = sh
	w.set_shader_param("deep", Color(0.02, 0.22, 0.38))
	w.set_shader_param("shallow", Color(0.10, 0.38, 0.50))
	w.set_shader_param("haze", look.fog_color)
	w.set_shader_param("haze_top", look.fog_color.linear_interpolate(look.sky_horizon, 0.5))
	w.set_shader_param("sun_color", look.sun_color)
	w.set_shader_param("glint_col", look.sun_color.linear_interpolate(look.sky_horizon, 0.55))
	# the glitter path sits where the water mirrors the sun, so the shader needs the real
	# light direction rather than a guess
	var sdl: DirectionalLight = get_node_or_null("DirectionalLight") as DirectionalLight
	if sdl != null:
		w.set_shader_param("sun_dir", sdl.transform.basis.z)
	_M["water"] = w

# profile: list of [lat, height, material, step]; first entry is the road side edge
func _profiles() -> void:
	if theme == "docks":
		# concrete apron to the horizon on the yard side; quay edge and a drop to the harbour on the other
		var yard: Array = [
			[9.0, 0.0, "sh", 1], [10.0, 0.0, "sh", 1], [10.4, 0.14, "ckerb", 1],
			[14.0, 0.15, "apron", 1], [40.0, 0.15, "apron", 1], [120.0, 0.15, "apron", 3]]
		var quay: Array = [
			[9.0, 0.0, "sh", 1], [10.0, 0.0, "sh", 1], [10.4, 0.14, "ckerb", 1],
			[14.0, 0.15, "apron", 1], [56.0, 0.15, "apron", 1], [56.5, 0.15, "ckerb", 1],
			[56.7, -3.0, "ckerb", 1], [60.0, -3.0, "ckerb", 3]]
		_P[_inner] = {"pts": yard, "amp": 0.0, "l0": 24.0, "l1": 70.0}
		_P[-_inner] = {"pts": quay, "amp": 0.0, "l0": 24.0, "l1": 70.0}
		return
	if theme == "rainy":
		# dead flat city blocks: kerb, pavement, then dark plaza ground the towers stand on
		var blocks: Array = [
			[9.0, 0.0, "sh", 1], [10.0, 0.0, "sh", 1], [10.4, 0.14, "ckerb", 1],
			[16.0, 0.15, "verge", 1], [24.0, 0.15, "city", 1], [70.0, 0.15, "city", 2]]
		_P[-1.0] = {"pts": blocks, "amp": 0.0, "l0": 24.0, "l1": 70.0}
		_P[1.0] = {"pts": blocks, "amp": 0.0, "l0": 24.0, "l1": 70.0}
		return
	if theme == "snowy":
		var mt: Array = [
			[9.0, 0.0, "sh", 1], [10.8, 0.12, "verge", 1], [BARRIER, 0.55, "snow", 1],
			[18.0, 0.3, "snow", 1], [32.0, 2.0, "snow", 1], [52.0, 8.0, "snow", 1],
			[70.0, 20.0, "snow", 1], [92.0, 38.0, "rock", 2], [118.0, 54.0, "rock", 3],
			[150.0, 74.0, "snow", 3], [186.0, 56.0, "rock", 4], [246.0, 102.0, "rock", 5],
			[320.0, 140.0, "snow", 6]]
		# the ridge bands used to be dead straight inside 70 m, which is exactly where the chase
		# camera looks, so every snow/rock boundary read as a ruled line. Noise now starts at 22 m.
		_P[-1.0] = {"pts": mt, "amp": 20.0, "l0": 22.0, "l1": 120.0}
		_P[1.0] = {"pts": mt, "amp": 20.0, "l0": 22.0, "l1": 120.0}
		return
	if theme == "desert":
		var wall: Array = [
			[9.0, 0.0, "sh", 1], [10.8, -0.06, "verge", 1], [BARRIER, -0.12, "verge", 1],
			[19.0, 0.0, "sand", 1], [30.0, 0.6, "dune", 1], [38.0, 6.0, "rock", 1],
			[46.0, 22.0, "rock", 1], [56.0, 30.0, "mesa", 1], [90.0, 30.0, "mesa", 2]]
		_P[-1.0] = {"pts": wall, "amp": 11.0, "l0": 30.0, "l1": 56.0}
		_P[1.0] = {"pts": wall, "amp": 9.0, "l0": 30.0, "l1": 56.0}
		return
	# coastal: the inside of the loop is the sea, the outside is a dry hillside
	var sea: Array = [
		[9.0, 0.0, "sh", 1], [10.6, -0.05, "verge", 1], [BARRIER, -0.18, "verge", 1],
		[18.0, -0.30, "verge", 1], [23.0, -0.9, "grass", 1], [26.0, -3.2, "rock", 1],
		[31.0, -9.6, "rock", 1], [36.0, -10.6, "sand", 1], [41.0, -11.1, "sand", 1],
		[47.0, -12.4, "sand", 1]]
	var hill: Array = [
		[9.0, 0.0, "sh", 1], [10.6, -0.05, "verge", 1], [BARRIER, -0.1, "verge", 1],
		[17.0, 0.15, "grass", 1], [30.0, 1.6, "grass", 1], [48.0, 4.0, "hill", 1],
		[80.0, 6.0, "hill", 2]]
	_P[-_inner] = {"pts": sea, "amp": 0.0, "l0": 30.0, "l1": 60.0}
	_P[_inner] = {"pts": hill, "amp": 4.5, "l0": 20.0, "l1": 70.0}

# ---------------------------------------------------------------------------
# terrain helpers
# ---------------------------------------------------------------------------
func _vn(ix: int, iy: int, seed_i: int) -> float:
	return TrackGen.hash1(((ix % _noise_k) + _noise_k) % _noise_k * 7919 + iy * 104729, seed_i)

func _noise(d: float, lat: float, side: float) -> float:
	var x: float = d / _len * float(_noise_k)
	var y: float = lat / 38.0
	var ix: int = int(floor(x))
	var iy: int = int(floor(y))
	var fx: float = x - float(ix)
	var fy: float = y - float(iy)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var s: int = 11 if side > 0.0 else 23
	var a: float = lerp(_vn(ix, iy, s), _vn(ix + 1, iy, s), fx)
	var b: float = lerp(_vn(ix, iy + 1, s), _vn(ix + 1, iy + 1, s), fx)
	var n1: float = lerp(a, b, fy)
	# second octave
	var x2: float = x * 2.1
	var y2: float = lat / 17.0
	var jx: int = int(floor(x2))
	var jy: int = int(floor(y2))
	var gx: float = x2 - float(jx)
	var gy: float = y2 - float(jy)
	var a2: float = lerp(_vn(jx, jy, s + 5), _vn(jx + 1, jy, s + 5), gx)
	var b2: float = lerp(_vn(jx, jy + 1, s + 5), _vn(jx + 1, jy + 1, s + 5), gx)
	var n2: float = lerp(a2, b2, gy)
	return (n1 - 0.5) * 2.0 * 0.75 + (n2 - 0.5) * 2.0 * 0.25

var _band: bool = false

func _bandc(c: Color, y: float, d: float) -> Color:
	# rock strata: horizontal bands of lighter and darker layers
	var k: float = 0.80 + 0.20 * sin(y * 1.55 + sin(d * 0.03) * 1.3) + 0.08 * sin(y * 5.3)
	return Color(c.r * k, c.g * k, c.b * k, 1.0)

func _tint(col: Color, d: float, lat: float, side: float, jit: float) -> Color:
	# large-scale colour patches so the ground texture does not read as a repeating tile
	var k: float = 1.0 + (_noise(d * 1.7, lat * 2.2, side + 3.0) - 0.0) * jit * 2.4
	return Color(col.r * k, col.g * k * (1.0 + (k - 1.0) * 0.3), col.b * k, 1.0)

func _noise_h(P: Dictionary, i: int, lat: float, side: float) -> float:
	var amp: float = P["amp"]
	if amp == 0.0:
		return 0.0
	var w: float = clamp((lat - float(P["l0"])) / max(1.0, float(P["l1"]) - float(P["l0"])), 0.0, 1.0)
	if w <= 0.0:
		return 0.0
	return amp * w * (0.35 + _noise(_dist[i], lat, side))

func _prof_h(P: Dictionary, lat: float) -> float:
	var pts: Array = P["pts"]
	for k in range(1, pts.size()):
		if lat <= pts[k][0]:
			var t: float = (lat - pts[k - 1][0]) / max(0.001, pts[k][0] - pts[k - 1][0])
			return lerp(pts[k - 1][1], pts[k][1], t)
	return pts[pts.size() - 1][1]

func _gy(i: int, side: float, lat: float) -> float:
	var P: Dictionary = _P[side]
	return _pts[i].y + _prof_h(P, lat) + _noise_h(P, i, lat, side)

func _right(i: int) -> Vector3:
	return Vector3(-_fwd[i].z, 0, _fwd[i].x)

func _vp(i: int, side: float, lat: float, h: float, P: Dictionary) -> Vector3:
	var p: Vector3 = _pts[i] + _right(i) * side * lat
	var nh: float = 0.0
	if P.size() > 0:
		nh = _noise_h(P, i, lat, side)
	return Vector3(p.x, p.y + h + nh, p.z)

func _seg(buf: TrackGen.Buf, side: float, i0: int, i1: int, step: int, a: Array, b: Array, col: Color, uscale: float, jit: float, P: Dictionary) -> void:
	var start: int = buf.v.size()
	var i: int = i0
	while i < i1:
		var j: int = int(min(i + step, i1))
		var a0: Vector3 = _vp(i, side, a[0], a[1], P)
		var b0: Vector3 = _vp(i, side, b[0], b[1], P)
		var a1: Vector3 = _vp(j, side, a[0], a[1], P)
		var b1: Vector3 = _vp(j, side, b[0], b[1], P)
		var ua: float = a[0] * side * uscale + 0.5
		var ub: float = b[0] * side * uscale + 0.5
		var ca: Color = col
		var cb: Color = col
		var ca1: Color = col
		var cb1: Color = col
		if jit > 0.0:
			ca = _tint(col, _dist[i], a[0], side, jit)
			cb = _tint(col, _dist[i], b[0], side, jit)
			ca1 = _tint(col, _dist[j], a[0], side, jit)
			cb1 = _tint(col, _dist[j], b[0], side, jit)
		if _band:
			ca = _bandc(ca, a0.y, _dist[i])
			cb = _bandc(cb, b0.y, _dist[i])
			ca1 = _bandc(ca1, a1.y, _dist[j])
			cb1 = _bandc(cb1, b1.y, _dist[j])
		buf.tri_c(a0, b0, a1, Vector2(ua, _dist[i]), Vector2(ub, _dist[i]), Vector2(ua, _dist[j]), ca, cb, ca1)
		buf.tri_c(b0, b1, a1, Vector2(ub, _dist[i]), Vector2(ub, _dist[j]), Vector2(ua, _dist[j]), cb, cb1, ca1)
		i = j
	var k0: int = start
	while k0 < buf.v.size():
		if buf.n[k0].y < -0.5:
			var tv: Vector3 = buf.v[k0 + 1]
			buf.v[k0 + 1] = buf.v[k0 + 2]
			buf.v[k0 + 2] = tv
			var tu: Vector2 = buf.uv[k0 + 1]
			buf.uv[k0 + 1] = buf.uv[k0 + 2]
			buf.uv[k0 + 2] = tu
			var tc: Color = buf.c[k0 + 1]
			buf.c[k0 + 1] = buf.c[k0 + 2]
			buf.c[k0 + 2] = tc
			var nn: Vector3 = -buf.n[k0]
			buf.n[k0] = nn
			buf.n[k0 + 1] = nn
			buf.n[k0 + 2] = nn
		k0 += 3

# ---------------------------------------------------------------------------
# ground
# ---------------------------------------------------------------------------
var _ground_keys: Array = ["asph", "sh", "kerb", "ckerb", "verge", "grass", "hill", "rock", "sand", "dune", "mesa", "snow", "city", "apron"]
var _noncollide: Array = []
# ground bands that start at or beyond this lat are scenery only: drawn, but not in the collision mesh
const COL_LAT: float = 140.0
var _nocol: Dictionary = {}

func _build_ground() -> void:
	_profiles()
	var i0: int = 0
	var i1: int = _n - 1
	var none: Dictionary = {}
	# road
	_seg(_buf("asph"), 1.0, i0, i1, 1, [-ROAD_HALF, 0.0], [ROAD_HALF, 0.0], Color(1, 1, 1), 1.0 / (ROAD_HALF * 2.0), 0.06, none)
	for side in [-1.0, 1.0]:
		var P: Dictionary = _P[side]
		# near zone: corners get a sloped kerb
		var s: int = i0
		while s < i1:
			var c: bool = _corner[s]
			var e: int = s
			while e < i1 and _corner[e] == c:
				e += 1
			if c:
				_seg(_buf("kerb"), side, s, e, 1, [ROAD_HALF, 0.02], [ROAD_HALF + 0.3, 0.07], Color(1, 1, 1), 0.0, 0.05, none)
				_seg(_buf("kerb"), side, s, e, 1, [ROAD_HALF + 0.3, 0.07], [ROAD_HALF + 1.25, 0.07], Color(1, 1, 1), 0.0, 0.05, none)
				_seg(_buf("kerb"), side, s, e, 1, [ROAD_HALF + 1.25, 0.07], [ROAD_HALF + 1.5, 0.0], Color(1, 1, 1), 0.0, 0.05, none)
				_seg(_buf("sh"), side, s, e, 1, [ROAD_HALF + 1.5, 0.0], [9.0, 0.0], Color(1, 1, 1), 1.0 / 6.0, 0.08, none)
			else:
				_seg(_buf("sh"), side, s, e, 1, [ROAD_HALF, 0.0], [9.0, 0.0], Color(1, 1, 1), 1.0 / 6.0, 0.08, none)
			s = e
		# profile
		var pts: Array = P["pts"]
		for k in range(1, pts.size()):
			var a: Array = pts[k - 1]
			var b: Array = pts[k]
			var mk: String = b[2]
			var us: float = 1.0 / 8.0
			_band = (mk == "rock" or mk == "mesa") and theme == "desert"
			var gb: TrackGen.Buf = _buf(mk)
			var gv0: int = gb.v.size()
			_seg(gb, side, i0, i1, int(b[3]), a, b, Color(1, 1, 1), us, 0.16, P)
			# collision covers the ground within COL_LAT of the road; the bands beyond it are
			# scenery the car can never reach, so they are drawn but kept out of the collision mesh
			if a[0] >= COL_LAT:
				if not _nocol.has(mk):
					_nocol[mk] = []
				_nocol[mk].append(Vector2(gv0, gb.v.size()))
	_band = false
	# collision: everything within 140 m of the road
	_ground_collision()

func _ground_collision() -> void:
	pass

# ---------------------------------------------------------------------------
# props
# ---------------------------------------------------------------------------
func _armco(side: float, ia: int, ib: int) -> void:
	var rail: TrackGen.Buf = _buf("wall")
	var prop: TrackGen.Buf = _buf("prop")
	var L: Color = Color(0.74, 0.76, 0.78)
	var D: Color = Color(0.50, 0.52, 0.55)
	var none: Dictionary = {}
	_seg(rail, side, ia, ib, 1, [BARRIER, 0.42], [BARRIER, 0.55], L, 0.0, 0.0, none)
	_seg(rail, side, ia, ib, 1, [BARRIER, 0.55], [BARRIER + 0.07, 0.62], D, 0.0, 0.0, none)
	_seg(rail, side, ia, ib, 1, [BARRIER + 0.07, 0.62], [BARRIER, 0.69], D, 0.0, 0.0, none)
	_seg(rail, side, ia, ib, 1, [BARRIER, 0.69], [BARRIER, 0.82], L, 0.0, 0.0, none)
	_seg(rail, side, ia, ib, 1, [BARRIER, 0.82], [BARRIER + 0.1, 0.84], D, 0.0, 0.0, none)
	for i in range(ia, ib, 2):
		var rr: Vector3 = _right(i) * side
		var bb: Basis = Basis(_right(i), Vector3.UP, -_fwd[i])
		TrackGen.box(prop, _pts[i] + rr * (BARRIER + 0.2) + Vector3(0, 0.38 + _gh(i, side, BARRIER) - _pts[i].y, 0), bb, Vector3(0.1, 0.82, 0.1), Color(0.35, 0.36, 0.38))

func _gh(i: int, side: float, lat: float) -> float:
	return _gy(i, side, lat)

func _build_props() -> void:
	var none: Dictionary = {}
	for side in [-1.0, 1.0]:
		_armco(side, 0, _n - 1)
		TrackGen.wall_col(_col, _pts, _fwd, 0, _n - 1, side, BARRIER - 0.4, -0.6, 1.2)
	_markings()
	_start_area()
	_vegetation()
	_buildings()

func _markings() -> void:
	var b: TrackGen.Buf = _buf("line")
	var d: float = 0.0
	var i: int = 0
	while i < _n - 2:
		if _dist[i] >= d:
			d += 12.0
			var f: Vector3 = _fwd[i]
			var r: Vector3 = _right(i)
			TrackGen.rect(b, _pts[i] + f * 1.5, f, r, 1.5, 0.07, 0.018, Color(0.9, 0.9, 0.86))
		i += 1

func _start_area() -> void:
	var b: TrackGen.Buf = _buf("line")
	var prop: TrackGen.Buf = _buf("prop")
	for gdv in [6.0, 15.0, 24.0, 33.0]:
		var i: int = int(gdv / STEP)
		var gp: Vector3 = _pts[i]
		var gf: Vector3 = _fwd[i]
		var gr: Vector3 = _right(i)
		for lat in [-2.6, 2.6]:
			var c0: Vector3 = gp + gr * lat + gf * 1.2
			TrackGen.rect(b, c0 + gf * 2.6, gf, gr, 0.06, 1.0, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b, c0, gf, gr, 0.06, 0.45, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b, c0 + gr * 1.0 + gf * 1.2, gf, gr, 1.4, 0.06, 0.016, Color(0.93, 0.93, 0.9))
			TrackGen.rect(b, c0 - gr * 1.0 + gf * 1.2, gf, gr, 1.4, 0.06, 0.016, Color(0.93, 0.93, 0.9))
	var si: int = 11
	var sp: Vector3 = _pts[si]
	var sf: Vector3 = _fwd[si]
	var sr: Vector3 = _right(si)
	for ci in range(30):
		for ro in range(2):
			var white: bool = (ci + ro) % 2 == 0
			var cp: Vector3 = sp + sr * (-7.25 + 0.5 * float(ci)) + sf * (0.25 * (1.0 if ro == 0 else -1.0))
			TrackGen.rect(b, cp, sf, sr, 0.25, 0.25, 0.018, Color(0.93, 0.93, 0.91) if white else Color(0.05, 0.05, 0.06))
	var bg: Basis = Basis(sr, Vector3.UP, -sf)
	for sd in [-1.0, 1.0]:
		TrackGen.box(prop, sp + sr * sd * 9.6 + Vector3(0, 3.6, 0), bg, Vector3(0.7, 7.2, 0.7), Color(0.78, 0.8, 0.84))
	TrackGen.box(prop, sp + Vector3(0, 7.0, 0), bg, Vector3(20.4, 1.5, 0.6), Color(0.85, 0.86, 0.9))
	TrackGen.box(prop, sp + Vector3(0, 7.0, 0) - sf * 0.33, bg, Vector3(19.0, 1.0, 0.06), Color(0.10, 0.20, 0.50))
	TrackGen.box(prop, sp + Vector3(0, 6.1, 0) - sf * 0.2, bg, Vector3(9.0, 0.25, 0.3), Color(0.15, 0.15, 0.17))

func _vegetation() -> void:
	if theme == "docks":
		_docks_dressing()
		return
	if theme == "rainy":
		_rainy_dressing()
		return
	if theme == "snowy":
		_snow_dressing()
		return
	if theme == "desert":
		_desert_dressing()
		return
	var prop: TrackGen.Buf = _buf("prop")
	var leaf: TrackGen.Buf = _buf("leaf")
	var last: float = -100.0
	for i in range(0, _n - 1):
		if _dist[i] - last < 5.0:
			continue
		last = _dist[i]
		if _dist[i] > 20.0 and _dist[i] < 120.0:
			continue
		for side in [-1.0, 1.0]:
			var out: bool = side == _inner
			var dens: float = 0.75 if out else 0.18
			if _rng.randf() > dens:
				continue
			var lat: float = (16.0 + _rng.randf() * _rng.randf() * 55.0) if out else (14.5 + _rng.randf() * 7.0)
			var pos: Vector3 = _pts[i] + _right(i) * side * lat
			pos.y = _gy(i, side, lat) - 0.05
			var big: bool = out and _rng.randf() < 0.7
			TrackGen.tree(prop, leaf, pos, (0.9 + _rng.randf() * 0.8) if big else (0.3 + _rng.randf() * 0.3), _rng, big and _rng.randf() < 0.55)

var _rain: CPUParticles = null
# the rain's own fall speed, so the apparent velocity can be worked out against the camera's motion
# 12 m/s, not 45: 45 m/s is 162 km/h, sixteen times real rain. At 45 a drop moved 0.75 m per frame at
# 60 fps, which is longer than the streak, so the streak was one frame of travel and read as a scratch.
# At 12 m/s the same streak spans about three and a half frames of motion, and each drop lives five
# times as long, so density goes up without adding a particle.
const _RAIN_FALL: float = 12.0
var _rain_mat: ShaderMaterial = null
var _rain_overlay: CanvasLayer = null
var _rain_overlay_mat: ShaderMaterial = null
var _cam_prev: Vector3 = Vector3.ZERO
var _cam_vel: Vector3 = Vector3.ZERO
var _snow: CPUParticles = null
var _dust: CPUParticles = null
var _dust_lift: Array = []
var _dust_haze: CPUParticles = null
# PARKED (not shipped, not deleted). Two rounds of desert dust were built and neither read on screen,
# so the whole effect sits behind _dust_enabled = false until there is a better idea.
#
# What was tried, and why it did not read:
# - Round one, a soft near-square billboard at low alpha: read as countable orbs, not sand.
# - Round two, wide and low quads (6 x 0.8 m, emission box 26 x 0.5 x 14 m at road level, BLEND_MODE_MIX
#   because additive dust reads as light, albedo 0.80/0.64/0.44 at alpha 0.11): read as thin drizzle,
#   not sand in the air.
# - Round two alt, sheets aligned to apparent velocity (85b2f44): same drizzle read.
# - Round two alt, large slow wisps plus a ground haze (haze 4.5 x 0.6 m at alpha 0.07): too subtle to
#   notice unless you are told it is there, so it is per-frame work on the phone for nothing. One wisp
#   also came near the near plane and showed as an orange artefact bottom right of frame.
# Both variants are kept so a future attempt starts from here. _dust_wisps selects between them:
# true = wisps plus haze, false = the velocity-aligned streak sheet.
var _dust_enabled: bool = false
var _dust_wisps: bool = true

func _rain_fx() -> void:
	# falling rain: thin short streaks, dense and fast, slight slant, in a tight box
	# around the camera so the sky beyond stays clean. No screen overlay.
	var rain: CPUParticles = CPUParticles.new()
	rain.name = "RainParticles"
	rain.amount = Settings.get_particle_budget() * 3
	rain.lifetime = 1.0
	rain.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	# Density experiment: a 26 x 26 m footprint at 72 to 384 drops is a tenth of a drop per square
	# metre, and no count a phone can afford makes that read as rain. The footprint is 10 x 10 m and
	# the volume is 12 m tall instead of a 1 m slab, so the same drops are about seven times denser and
	# spawn at staggered heights rather than falling as one synchronised curtain.
	rain.emission_box_extents = Vector3(5.0, 6.0, 5.0)
	rain.direction = Vector3(0.06, -1.0, 0.10)
	rain.initial_velocity = _RAIN_FALL
	rain.spread = 8.0
	rain.local_coords = false
	var mesh: CubeMesh = CubeMesh.new()
	# a 0.012 m hair vanishes against the bright overcast sky; thicker and slightly longer, and a touch
	# more opaque, so it reads against a light background and not only against dark buildings.
	mesh.size = Vector3(0.03, 0.70, 0.03)
	# The streak has to point along the drop's motion as the camera sees it, and that direction changes
	# every frame. Rotating the particle NODE rotates the emission box with it (measured: at 93 km/h the
	# apparent velocity is nearly horizontal, the 12 m tall box became a horizontal slab and the rain left
	# the frame), so the rotation lives in the material and the node keeps an identity basis.
	var sh: Shader = Shader.new()
	sh.code = "shader_type spatial;\n" \
		+ "render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;\n" \
		+ "uniform vec3 axis_x = vec3(1.0, 0.0, 0.0);\n" \
		+ "uniform vec3 axis_y = vec3(0.0, 1.0, 0.0);\n" \
		+ "uniform vec3 axis_z = vec3(0.0, 0.0, 1.0);\n" \
		+ "uniform float len_scale = 1.0;\n" \
		+ "uniform vec4 tint : hint_color = vec4(0.72, 0.78, 0.86, 0.45);\n" \
		+ "void vertex() {\n" \
		+ "	vec3 p = VERTEX;\n" \
		+ "	p.y *= len_scale;\n" \
		+ "	VERTEX = axis_x * p.x + axis_y * p.y + axis_z * p.z;\n" \
		+ "}\n" \
		+ "void fragment() {\n" \
		+ "	ALBEDO = tint.rgb;\n" \
		+ "	ALPHA = tint.a;\n" \
		+ "}\n"
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_param("tint", Color(0.72, 0.78, 0.86, 0.45))
	mesh.material = mat
	_rain_mat = mat
	rain.mesh = mesh
	add_child(rain)
	_rain = rain
	set_process(true)

func _rain_overlay_fx() -> void:
	# Screen-space rain. Particles cannot carry this: the visible volume for a forward camera is about
	# 15,000 cubic metres, so 72 drops is one drop per 200 m3 and no phone-affordable count fills it. The
	# overlay gives density, the particle system (kept, low count) gives parallax and drops that are
	# genuinely between the camera and the car.
	#
	# The perspective fake is the whole trick: streak length and speed both rise with distance from the
	# centre of the screen, because a streak near the edge is closer to the camera. Constant length and
	# speed reads as a dirty lens instead of weather.
	#
	# Layer 5 draws over the 3D view but under the post-process layer (10) and the HUD (20), so the
	# effect never covers the speedometer or the minimap.
	var cl: CanvasLayer = CanvasLayer.new()
	cl.name = "RainOverlay"
	cl.layer = 5
	var rect: ColorRect = ColorRect.new()
	rect.name = "RainStreaks"
	rect.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = "shader_type canvas_item;\n" \
		+ "render_mode blend_mix, unshaded;\n" \
		+ "uniform float speed01 = 0.0;\n" \
		+ "uniform float density = 1.0;\n" \
		+ "uniform vec4 tint : hint_color = vec4(0.80, 0.85, 0.92, 0.70);\n" \
		+ "float hash11(float n) { return fract(sin(n * 78.233) * 43758.5453); }\n" \
		+ "void fragment() {\n" \
		+ "	vec2 c = SCREEN_UV - vec2(0.5, 0.5);\n" \
		+ "	vec2 p = vec2(c.x * 1.7778, c.y);\n" \
		+ "	float edge = clamp(abs(p.x) * 1.5, 0.0, 1.0);\n" \
		+ "	vec2 dir = normalize(vec2(p.x * 1.8, -1.0));\n" \
		+ "	vec2 q = vec2(-dir.y, dir.x);\n" \
		+ "	float along = dot(p, dir);\n" \
		+ "	float across = dot(p, q);\n" \
		+ "	float len = mix(0.05, 0.115, min(edge, 0.85));\n" \
		+ "	float spd = mix(0.6, 1.9, edge) * (0.35 + 1.1 * speed01);\n" \
		+ "	float acc = 0.0;\n" \
		+ "	for (int i = 0; i < 3; i++) {\n" \
		+ "		float fi = float(i);\n" \
		+ "		float cols = 55.0 + 45.0 * fi;\n" \
		+ "		float colf = across * cols + fi * 13.0;\n" \
		+ "		float col = floor(colf);\n" \
		+ "		float h = hash11(col + fi * 37.0);\n" \
		+ "		if (h < 0.72) { continue; }\n" \
		+ "		float phase = fract(along / len + TIME * spd * (0.7 + 0.6 * h) + h * 5.0);\n" \
		+ "		float dash = smoothstep(0.0, 0.25, phase) * (1.0 - smoothstep(0.25, 0.85, phase));\n" \
		+ "		float thin = 1.0 - smoothstep(0.0, 0.14, abs(fract(colf) - 0.5));\n" \
		+ "		acc += dash * thin * (0.55 + 0.45 * edge);\n" \
		+ "	}\n" \
		+ "	float bottom = smoothstep(0.74, 1.0, SCREEN_UV.y);\n" \
		+ "	float a = acc * 0.30 * density * tint.a;\n" \
		+ "	a *= (1.0 - 0.45 * edge);\n" \
		+ "	a *= (1.0 - 0.85 * bottom);\n" \
		+ "	COLOR = vec4(tint.rgb, clamp(a, 0.0, 0.34));\n" \
		+ "}\n"
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_param("tint", Color(0.80, 0.85, 0.92, 0.70))
	rect.material = mat
	cl.add_child(rect)
	add_child(cl)
	print("[rain] overlay layer %d rect %s viewport %s" % [cl.layer, str(rect.rect_size), str(get_viewport().size)])
	_rain_overlay = cl
	_rain_overlay_mat = mat

func _snow_fx() -> void:
	# falling snow: slow drifting flakes in a box above the camera. Snow falls at roughly one to
	# two metres a second, so the velocity is slow and gravity is nearly off; the drift and the
	# per-flake size variation are what stop it reading as a uniform curtain.
	# The box sits around the camera and the flakes fall through the whole view, which is what puts
	# snow low in the frame as well as in the sky. A flake that drifts within two metres of the lens is
	# faded out in the shader (near_kill / near_fade), because a particle 20 cm from the camera draws
	# at full size and paints a block across the frame.
	# Tiered off the same particle budget the rain uses.
	#
	# Two things anyone measuring this will get wrong, both measured the hard way:
	# 1. There is NO per-flake distance fade available for CPUParticles in GLES2. The multimesh
	#    per-instance transform is applied after vertex(), so MODELVIEW * VERTEX returns the same
	#    distance for every flake (forcing near_fade 30 m dimmed the whole field uniformly: 86093 ->
	#    70447 changed pixels), and a fragment VIEW distance fades the whole field too (30 m -> 28129,
	#    2 m -> 1926). A near flake has to be handled geometrically or with a smaller flake, not with
	#    a fade in the particle shader.
	# 2. A pixel diff is the wrong instrument for a particle system. CPUParticles has no seed
	#    property in 3.6.3 and seeding the global RNG does not pin it: two renders of the same build
	#    with the same seed differed by 48507 pixels, and one flake passing the lens can cover 20000
	#    of them. Render ten frames spread over a second or two from a fixed camera, average them,
	#    and compare the averages: particle noise averages out, density and coverage do not.
	var snow: CPUParticles = CPUParticles.new()
	snow.name = "SnowParticles"
	snow.amount = min(Settings.get_particle_budget() * 40, 3000)
	snow.lifetime = 6.0
	snow.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(14.0, 4.0, 14.0)
	snow.direction = Vector3(0.20, -1.0, 0.12)
	snow.spread = 14.0
	snow.gravity = Vector3(0.0, -0.25, 0.0)
	snow.initial_velocity = 1.6
	snow.initial_velocity_random = 0.5
	snow.scale_amount = 1.0
	snow.scale_amount_random = 0.6
		# local_coords true: the flakes ride with the camera node instead of being left behind in world
	# space. With world-space flakes and a camera doing 9 m/s (67 m/s at 240 km/h) the emission box
	# outruns its own snow and only the last second of it is ever on screen, which is why the field
	# measured dense in the numbers and looked like eight flakes.
	snow.local_coords = true
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.075, 0.075)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
	mat.flags_transparent = true
	mat.albedo_color = Color(0.96, 0.98, 1.0, 0.7)
	mat.albedo_texture = _flake_tex()
	mesh.material = mat
	snow.mesh = mesh
	add_child(snow)
	_snow = snow
	set_process(true)

func _flake_tex() -> ImageTexture:
	# soft radial alpha, generated rather than shipped: one 32x32 texture, no new dependency,
	# no import step, so a flake reads as a dot instead of a hard-edged white square.
	var img: Image = Image.new()
	img.create(32, 32, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(32):
		for x in range(32):
			var dx: float = (float(x) + 0.5) / 16.0 - 1.0
			var dy: float = (float(y) + 0.5) / 16.0 - 1.0
			var d: float = sqrt(dx * dx + dy * dy)
			# solid core with a short soft edge: a fully soft falloff made the flakes read as
			# nothing at all on a pale overcast sky, a hard edge made them read as white squares.
			var a: float = clamp((1.0 - clamp(d, 0.0, 1.0)) * 2.4, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex

func _dust_fx() -> void:
	# Sand streaming low across the road, plus a thin lift of dust at the shoulders. Two systems, two
	# draw calls, no shader, no asset. Streaks are stretched along their own velocity (BILLBOARD_PARTICLES)
	# because a round dot at 240 km/h is invisible: it is the length along the motion that reads in a
	# single frame. Tuned off the particle budget like the rain and the snow.
	var b: int = Settings.get_particle_budget()
	var tex: ImageTexture = _flake_tex()
	# sheet: the sand itself, crossing the road at car height
	if not _dust_wisps:
		_streak_sheet(b, tex)
	if _dust_wisps:
		_wisp_sheet(b, tex)
	# lift: dust off the shoulders, slower and much fainter. Two systems, one per shoulder, offset
	# 12 m lateral, because a single box centred on the camera put the dust in a ring around the car
	# and it read as tyre smoke. Wind through a canyon does not put a cloud over the car: it moves
	# sand across the floor and lifts dust where it hits the shoulders and the barriers.
	for side in [-1.0, 1.0]:
		var lift: CPUParticles = CPUParticles.new()
		lift.name = "DustLift" + ("L" if side < 0.0 else "R")
		lift.amount = int(b * 1.5)
		lift.lifetime = 2.6
		lift.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
		lift.emission_box_extents = Vector3(3.5, 0.8, 9.0)
		lift.direction = Vector3(1.0, 0.25, 0.2)
		lift.spread = 30.0
		lift.gravity = Vector3(0.0, 0.25, 0.0)
		lift.initial_velocity = 2.0
		lift.initial_velocity_random = 1.0
		lift.scale_amount = 1.0
		lift.scale_amount_random = 0.7
		lift.local_coords = true
		var m2: QuadMesh = QuadMesh.new()
		m2.size = Vector2(1.4, 1.4)
		var s2: SpatialMaterial = SpatialMaterial.new()
		s2.flags_unshaded = true
		s2.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
		s2.flags_transparent = true
		# warm and thick enough to composite warm over dark tarmac: at alpha 0.16 the blend was mostly
		# road, which is why the lift came out grey instead of sand.
		s2.albedo_color = Color(0.88, 0.70, 0.45, 0.30)
		s2.albedo_texture = tex
		m2.material = s2
		lift.mesh = m2
		add_child(lift)
		_dust_lift.append(lift)
	set_process(true)

func _streak_sheet(b: int, tex: ImageTexture) -> void:
	# the streak sheet: many short velocity-aligned dashes. At 336 particles in 864 cubic metres
	# (0.4 per cubic metre) this rendered as rain rather than sand; kept behind _dust_wisps so the
	# two can be rendered at the same frame and compared.
	var sheet: CPUParticles = CPUParticles.new()
	sheet.name = "DustSheet"
	sheet.amount = int(b * 14.0)
	sheet.lifetime = 0.9
	sheet.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	sheet.emission_box_extents = Vector3(15.0, 0.9, 8.0)
	sheet.direction = Vector3(1.0, -0.06, 0.25)
	sheet.spread = 20.0
	sheet.gravity = Vector3(0.0, -0.6, 0.0)
	sheet.initial_velocity = 12.0
	sheet.initial_velocity_random = 3.0
	sheet.scale_amount = 1.0
	sheet.scale_amount_random = 0.6
	sheet.local_coords = true
	var m1: QuadMesh = QuadMesh.new()
	# Long axis on Y with BILLBOARD_PARTICLES, which aligns the quad's Y to the particle's velocity as
	# seen by the camera: at 240 km/h the camera's own 67 m/s dominates the 12 m/s of wind, so the
	# apparent motion points away up the road and the streak must too.
	m1.size = Vector2(0.035, 0.34)
	var s1: SpatialMaterial = SpatialMaterial.new()
	s1.flags_unshaded = true
	s1.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	s1.flags_transparent = true
	s1.albedo_color = Color(0.78, 0.66, 0.48, 0.34)
	s1.albedo_texture = tex
	m1.material = s1
	sheet.mesh = m1
	add_child(sheet)
	_dust = sheet

func _wisp_sheet(b: int, tex: ImageTexture) -> void:
	# Wisps: fewer, much larger, low and translucent, sweeping across the road fast, plus a thin
	# haze hugging the tarmac. Big soft shapes moving fast read as sand; many small sharp dashes read
	# as rain whatever colour they are, and 336 streaks in 864 cubic metres is 0.4 per cubic metre
	# where blowing sand near the ground is hundreds.
	var wisp: CPUParticles = CPUParticles.new()
	wisp.name = "DustWisp"
	wisp.amount = int(b * 1.7)
	wisp.lifetime = 1.2
	wisp.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	wisp.emission_box_extents = Vector3(13.0, 0.25, 7.0)
	wisp.direction = Vector3(1.0, 0.08, 0.15)
	wisp.spread = 12.0
	wisp.gravity = Vector3(0.0, -0.2, 0.0)
	wisp.initial_velocity = 20.0
	wisp.initial_velocity_random = 4.0
	wisp.scale_amount = 1.0
	wisp.scale_amount_random = 0.8
	wisp.local_coords = true
	var m: QuadMesh = QuadMesh.new()
	# wide and low, not square: a soft near-square billboard at low alpha is a ball, which is why
	# forty of them read as forty countable orbs. Wide flat quads overlap into a sheet; square ones
	# never do, however many are added.
	m.size = Vector2(6.0, 0.8)
	var sm: SpatialMaterial = SpatialMaterial.new()
	sm.flags_unshaded = true
	sm.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
	sm.flags_transparent = true
	# normal alpha, never additive: dust is matter, and additive dust always reads as light. Warm and
	# a touch darker than the sky it sits against.
	sm.params_blend_mode = SpatialMaterial.BLEND_MODE_MIX
	sm.albedo_color = Color(0.80, 0.64, 0.44, 0.11)
	sm.albedo_texture = tex
	m.material = sm
	wisp.mesh = m
	add_child(wisp)
	_dust = wisp
	# haze: the thin layer that hugs the tarmac and gives the road a warm edge, no individual shapes
	var haze: CPUParticles = CPUParticles.new()
	haze.name = "DustHaze"
	haze.amount = int(b * 1.0)
	haze.lifetime = 2.0
	haze.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	haze.emission_box_extents = Vector3(14.0, 0.15, 10.0)
	haze.direction = Vector3(1.0, 0.02, 0.1)
	haze.spread = 8.0
	haze.gravity = Vector3(0.0, 0.0, 0.0)
	haze.initial_velocity = 6.0
	haze.initial_velocity_random = 2.0
	haze.scale_amount = 1.0
	haze.scale_amount_random = 0.6
	haze.local_coords = true
	var mh: QuadMesh = QuadMesh.new()
	mh.size = Vector2(4.5, 0.6)
	var sh2: SpatialMaterial = SpatialMaterial.new()
	sh2.flags_unshaded = true
	sh2.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
	sh2.flags_transparent = true
	sh2.params_blend_mode = SpatialMaterial.BLEND_MODE_MIX
	sh2.albedo_color = Color(0.84, 0.70, 0.50, 0.07)
	sh2.albedo_texture = tex
	mh.material = sh2
	haze.mesh = mh
	add_child(haze)
	_dust_haze = haze

func _process(_delta: float) -> void:
	if _rain == null and _snow == null and _dust == null:
		set_process(false)
		return
	var cam: Camera = get_viewport().get_camera()
	if cam == null:
		return
	if _rain_overlay_mat != null:
		var tgt: Object = cam.get("target")
		var kmh: float = 0.0
		if tgt != null and tgt.get("speed_kmh") != null:
			kmh = float(tgt.get("speed_kmh"))
		_rain_overlay_mat.set_shader_param("speed01", clamp(kmh / 240.0, 0.0, 1.0))
	if _rain != null:
		# 8 m rather than 15 m: with a 12 m tall volume the drops now span 2 to 14 m above the camera,
		# so some of them are down at the car instead of all of them being a slab overhead.
		var cam_now: Vector3 = cam.global_transform.origin
		if _delta > 0.0 and _cam_prev != Vector3.ZERO:
			var v: Vector3 = (cam_now - _cam_prev) / _delta
			# smoothed, because a single frame of camera motion is noisy and the streak angle should not
			# flicker: 0.15 of the new sample per frame settles in about a fifth of a second.
			_cam_vel = _cam_vel.linear_interpolate(v, 0.15)
		_cam_prev = cam_now
		# The streak must point along the drop's motion as the camera sees it: its own fall minus the
		# camera's velocity. Aligning the mesh's long axis (local Y) with that vector gives the radial fan
		# automatically - near vertical in the middle of the frame, leaning outward toward the edges - and
		# it scales with speed, so a crawling car gets near-vertical rain and a fast one gets streaks.
		var fall_dir: Vector3 = Vector3(0.06, -1.0, 0.10).normalized() * _RAIN_FALL
		var apparent: Vector3 = fall_dir - _cam_vel
		var ay: Vector3 = apparent.normalized()
		var ax: Vector3 = ay.cross(Vector3(0.0, 0.0, 1.0))
		if ax.length() < 0.01:
			ax = ay.cross(Vector3(1.0, 0.0, 0.0))
		ax = ax.normalized()
		var az: Vector3 = ax.cross(ay).normalized()
		if _rain_mat != null:
			_rain_mat.set_shader_param("axis_x", ax)
			_rain_mat.set_shader_param("axis_y", ay)
			_rain_mat.set_shader_param("axis_z", az)
			_rain_mat.set_shader_param("len_scale", clamp(apparent.length() / _RAIN_FALL, 1.0, 2.0))
		# The emitter rides ahead of the lens on both rain themes (rainy city, docks). A 10 m footprint centred on the camera
		# puts drops within a metre of it, and a 1.4 m streak at that range draws as a full-height white
		# bar across the frame. 15 m forward leaves the nearest drop about 9 m away even corner-on, which
		# is a 9 degree streak instead of a third of the screen. Nothing here touches a particle: it is
		# one basis read, one flatten, one add, on a transform this block already writes every frame.
		var rain_ahead: Vector3 = Vector3.ZERO
		if theme == "rainy" or theme == "docks":
			rain_ahead = -cam.global_transform.basis.z
			rain_ahead.y = 0.0
			rain_ahead = rain_ahead.normalized() * 15.0 if rain_ahead.length_squared() > 0.0001 else Vector3.ZERO
		_rain.global_transform.origin = cam_now + rain_ahead + Vector3(0.0, 8.0, 0.0)
	if _snow != null:
		_snow.global_transform.origin = cam.global_transform.origin + Vector3(0.0, 9.0, 0.0)
	# dust rides the camera and takes its basis from it, so "sideways" means across the road as the
	# camera sees it rather than a fixed world axis on a track that turns.
	if _dust_haze != null:
		_dust_haze.global_transform.basis = cam.global_transform.basis
		_dust_haze.global_transform.origin = cam.global_transform.origin + Vector3(0.0, -1.9, 0.0)
	if _dust != null:
		_dust.global_transform.basis = cam.global_transform.basis
		_dust.global_transform.origin = cam.global_transform.origin + Vector3(0.0, -1.6, 0.0)
	var li: int = 0
	for lf in _dust_lift:
		var side: float = -1.0 if li == 0 else 1.0
		var lp: CPUParticles = lf
		lp.global_transform.basis = cam.global_transform.basis
		lp.global_transform.origin = cam.global_transform.origin + cam.global_transform.basis.x * (side * 12.0) + Vector3(0.0, -0.8, 0.0)
		li += 1

func _conifer(buf: TrackGen.Buf, pos: Vector3, s: float) -> void:
	# spruce: trunk plus four stacked 7-sided cones, snow lying on the upper side of each
	var bs: Basis = Basis()
	TrackGen.box(buf, pos + Vector3(0, 0.9 * s, 0), bs, Vector3(0.35 * s, 1.8 * s, 0.35 * s), Color(0.22, 0.16, 0.12))
	var rot: float = _rng.randf() * TAU
	for k in range(4):
		var y0: float = (1.0 + float(k) * 1.55) * s
		var rad: float = (2.5 - float(k) * 0.52) * s
		var hgt: float = 2.7 * s
		var tip: Vector3 = pos + Vector3(0, y0 + hgt, 0)
		var green: Color = Color(0.09 + _rng.randf() * 0.03, 0.22 + _rng.randf() * 0.05, 0.13, 1.0)
		var snow: Color = green.linear_interpolate(Color(0.92, 0.95, 0.98), 0.45 + 0.1 * float(k))
		for q in range(7):
			var a0: float = rot + TAU * float(q) / 7.0
			var a1: float = rot + TAU * float(q + 1) / 7.0
			var p0: Vector3 = pos + Vector3(cos(a0) * rad, y0, sin(a0) * rad)
			var p1: Vector3 = pos + Vector3(cos(a1) * rad, y0, sin(a1) * rad)
			var mid: Vector3 = p0.linear_interpolate(tip, 0.45)
			var mid1: Vector3 = p1.linear_interpolate(tip, 0.45)
			buf.tri(p0, p1, mid, Vector2(), Vector2(), Vector2(), green)
			buf.tri(p1, mid1, mid, Vector2(), Vector2(), Vector2(), green)
			buf.tri(mid, mid1, tip, Vector2(), Vector2(), Vector2(), snow)

func _parked_car(pos: Vector3, f: Vector3, r: Vector3, col: Color) -> void:
	# parallel-parked car that reads in a still: wheels below the sills, stepped
	# hood/cabin silhouette, dark glass band, bumpers and lights; solid to drive against
	var prop: TrackGen.Buf = _buf("prop")
	var bs: Basis = Basis(r, Vector3.UP, -f)
	var dark: Color = Color(0.115, 0.115, 0.125)
	TrackGen.box(prop, pos + Vector3(0, 0.24, 0), bs, Vector3(1.66, 0.3, 4.2), dark)
	for sx in [-0.84, 0.84]:
		for sz in [-1.4, 1.4]:
			TrackGen.box(prop, pos + r * sx + f * sz + Vector3(0, 0.31, 0), bs, Vector3(0.26, 0.62, 0.66), dark)
	TrackGen.box(prop, pos + Vector3(0, 0.62, 0), bs, Vector3(1.78, 0.5, 4.35), col)
	TrackGen.box(prop, pos + Vector3(0, 1.06, 0) + f * 0.15, bs, Vector3(1.5, 0.42, 2.15), col.darkened(0.25))
	TrackGen.box(prop, pos + Vector3(0, 1.1, 0) + f * 0.15, bs, Vector3(1.56, 0.24, 1.95), Color(0.13, 0.15, 0.19))
	for sz in [-2.16, 2.16]:
		TrackGen.box(prop, pos + f * sz + Vector3(0, 0.5, 0), bs, Vector3(1.8, 0.2, 0.22), Color(0.17, 0.17, 0.19))
	for sx in [-0.58, 0.58]:
		TrackGen.box(prop, pos + r * sx + f * 2.18 + Vector3(0, 0.68, 0), bs, Vector3(0.34, 0.12, 0.06), Color(0.85, 0.84, 0.7))
		TrackGen.box(prop, pos + r * sx - f * 2.18 + Vector3(0, 0.68, 0), bs, Vector3(0.34, 0.1, 0.06), Color(0.6, 0.07, 0.06))
	TrackGen.box(_col, pos + Vector3(0, 0.6, 0), bs, Vector3(1.9, 1.2, 4.4), Color(1, 1, 1))

func _scatter_puddles() -> void:
	# puddles: irregular sky-mirror blobs clustered at the kerb and gutter lines where
	# water actually ponds, a few in the wheel tracks; fewer and better, never in corners
	var dpu: float = 40.0
	# The rainy city carries twice the standing water; every other theme keeps the original scatter
	# so its puddle layout does not move.
	var gap_lo: float = 30.0 if theme == "rainy" else 55.0
	var gap_hi: float = 34.0 if theme == "rainy" else 65.0
	var kerb_cut: float = 0.52 if theme == "rainy" else 0.60
	var outer_cut: float = 0.72 if theme == "rainy" else 0.80
	while dpu < _len - 25.0:
		var icl: int = int(dpu / STEP) % (_n - 1)
		dpu += gap_lo + _prng.randf() * gap_hi
		if _corner[icl]:
			continue
		var clside: float = 1.0 if _prng.randf() < 0.5 else -1.0
		var nbl: int = 1 + int(_prng.randf() * 2.99)
		for bl in range(nbl):
			var prb: float = _prng.randf()
			var plat: float
			if prb < kerb_cut:
				plat = clside * (6.1 + _prng.randf() * 1.1)
			elif prb < outer_cut:
				plat = clside * (7.6 + _prng.randf() * 1.2)
			else:
				plat = clside * (2.0 + _prng.randf() * 2.4)
			plat += (_prng.randf() - 0.5) * 1.2
			var pc: Vector3 = _pts[icl] + _right(icl) * plat + _fwd[icl] * (_prng.randf() - 0.5) * 14.0
			_puddle(pc, _fwd[icl], _right(icl))

func _puddle(c: Vector3, f: Vector3, r: Vector3) -> void:
	# one standing-water blob: bright middle fading to nothing at an irregular rim,
	# a triangle fan with per-vertex colour/alpha (soft edge, no hard outline)
	var pudb: TrackGen.Buf = _buf("pud")
	var rw: float = 0.8 + _prng.randf() * 1.4
	var rl: float = rw * (1.6 + _prng.randf() * 1.2)
	var rot: float = (_prng.randf() - 0.5) * 0.5
	var fr: Vector3 = f.rotated(Vector3.UP, rot)
	var rr: Vector3 = r.rotated(Vector3.UP, rot)
	var cen: Vector3 = c + Vector3(0, 0.010 + _prng.randf() * 0.006, 0)
	var ccol: Color = Color(0.60, 0.65, 0.72, 0.72)
	var ecol: Color = Color(0.10, 0.11, 0.13, 0.0)
	var ring: Array = []
	for j in range(10):
		var a: float = -6.28318 * float(j) / 10.0
		var rad: float = 0.65 + _prng.randf() * 0.5
		ring.append(cen + rr * cos(a) * rw * rad + fr * sin(a) * rl * rad)
	for j in range(10):
		var pa: Vector3 = ring[j]
		var pb: Vector3 = ring[(j + 1) % 10]
		pudb.tri_c(cen, pb, pa, Vector2(), Vector2(), Vector2(), ccol, ecol, ecol)

func _traffic_light(pos: Vector3, f: Vector3, r: Vector3) -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var bs: Basis = Basis(r, Vector3.UP, -f)
	TrackGen.box(prop, pos + Vector3(0, 1.9, 0), bs, Vector3(0.16, 3.8, 0.16), Color(0.13, 0.13, 0.14))
	TrackGen.box(prop, pos + Vector3(0, 3.9, 0), bs, Vector3(0.42, 1.1, 0.3), Color(0.10, 0.10, 0.11))
	TrackGen.box(prop, pos + f * 0.16 + Vector3(0, 4.22, 0), bs, Vector3(0.22, 0.22, 0.06), Color(0.75, 0.12, 0.10))
	TrackGen.box(prop, pos + f * 0.16 + Vector3(0, 3.9, 0), bs, Vector3(0.22, 0.22, 0.06), Color(0.80, 0.55, 0.10))
	TrackGen.box(prop, pos + f * 0.16 + Vector3(0, 3.58, 0), bs, Vector3(0.22, 0.22, 0.06), Color(0.15, 0.60, 0.25))

func _junction(i: int) -> void:
	# cross street: zebra over the carriageway, dark side streets running into the blocks, lights
	var prop: TrackGen.Buf = _buf("prop")
	var line: TrackGen.Buf = _buf("line")
	var f: Vector3 = _fwd[i]
	var r: Vector3 = _right(i)
	for zi in range(13):
		var lat: float = -6.2 + float(zi) * 0.95
		TrackGen.rect(line, _pts[i] + r * lat, f, r, 1.5, 0.24, 0.013, Color(0.9, 0.9, 0.88))
	for side in [-1.0, 1.0]:
		TrackGen.rect(prop, _pts[i] + r * side * 38.0, r, f, 22.0, 5.5, 0.16, Color(0.10, 0.10, 0.11))
		var tp: Vector3 = _pts[i] + r * side * 11.2
		tp.y = _gy(i, side, 11.2)
		_traffic_light(tp, f, r)

func _rainy_dressing() -> void:
	# street lamps every 38 m alternating sides, cold lit heads on 7 m poles
	var prop: TrackGen.Buf = _buf("prop")
	var lamp: TrackGen.Buf = _buf("lamp")
	var line: TrackGen.Buf = _buf("line")
	var pud: TrackGen.Buf = _buf("pud")
	var d: float = 20.0
	for i in range(0, _n - 1):
		if _dist[i] < d:
			continue
		d += 38.0
		var rr: Vector3 = _right(i)
		var bs: Basis = Basis(rr, Vector3.UP, -_fwd[i])
		for side2 in [-1.0, 1.0]:
			var base: Vector3 = _pts[i] + rr * side2 * 12.0
			base.y = _gy(i, side2, 12.0)
			TrackGen.box(prop, base + Vector3(0, 3.5, 0), bs, Vector3(0.22, 7.0, 0.22), Color(0.16, 0.17, 0.19))
			TrackGen.box(prop, base - rr * side2 * 1.3 + Vector3(0, 6.9, 0), bs, Vector3(2.8, 0.16, 0.16), Color(0.16, 0.17, 0.19))
			TrackGen.box(lamp, base - rr * side2 * 2.5 + Vector3(0, 6.8, 0), bs, Vector3(0.8, 0.25, 0.35), Color(1, 1, 1))
	# lane markings at +/-2.5 m so the 15 m carriageway reads as city lanes
	var dl: float = 0.0
	for i in range(0, _n - 1):
		if _dist[i] < dl:
			continue
		dl += 9.0
		for latl in [-2.5, 2.5]:
			TrackGen.rect(line, _pts[i] + _fwd[i] * 4.5 + _right(i) * latl, _fwd[i], _right(i), 2.0, 0.06, 0.011, Color(0.85, 0.85, 0.83))
	# parked cars in the parking lane, never in corners so the AI racing line stays clear
	var car_cols: Array = [Color(0.55, 0.42, 0.18), Color(0.22, 0.22, 0.25), Color(0.70, 0.70, 0.68), Color(0.52, 0.12, 0.10), Color(0.62, 0.27, 0.06), Color(0.18, 0.28, 0.50)]
	var dc: float = 60.0
	var kc: int = 0
	var cside: float = 1.0
	while dc < _len - 30.0:
		var ic: int = int(dc / STEP) % (_n - 1)
		dc += 24.0 + _rng.randf() * 22.0
		if _rng.randf() < 0.3 or _corner[ic]:
			continue
		cside = -cside
		var cp: Vector3 = _pts[ic] + _right(ic) * cside * 8.75
		cp.y = 0.0
		_parked_car(cp, _fwd[ic], _right(ic), car_cols[kc % car_cols.size()])
		kc += 1
	_scatter_puddles()
	# two junctions break the run
	_junction(int(700.0 / STEP))
	_junction(int(1700.0 / STEP))
	# bus stops on the sidewalk
	for bd in [400.0, 1300.0, 2050.0]:
		var ib: int = int(bd / STEP) % (_n - 1)
		var bside: float = 1.0 if int(bd) % 2 == 0 else -1.0
		var bb: Vector3 = _pts[ib] + _right(ib) * bside * 12.5
		bb.y = _gy(ib, bside, 12.5)
		var bbs: Basis = Basis(_right(ib), Vector3.UP, -_fwd[ib])
		for px in [-1.6, 1.6]:
			TrackGen.box(prop, bb + _fwd[ib] * px + Vector3(0, 1.2, 0), bbs, Vector3(0.12, 2.4, 0.12), Color(0.14, 0.15, 0.17))
		TrackGen.box(prop, bb + Vector3(0, 2.45, 0), bbs, Vector3(1.4, 0.1, 3.9), Color(0.22, 0.24, 0.28))
		TrackGen.box(prop, bb + Vector3(0, 0.5, 0), bbs, Vector3(0.35, 0.08, 2.6), Color(0.30, 0.24, 0.16))
	# street name / parking signs on the sidewalk edge
	var ds: float = 90.0
	while ds < _len - 30.0:
		var isg: int = int(ds / STEP) % (_n - 1)
		ds += 100.0 + _rng.randf() * 40.0
		var sside: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var sp: Vector3 = _pts[isg] + _right(isg) * sside * 11.2
		sp.y = _gy(isg, sside, 11.2)
		var sbs: Basis = Basis(_right(isg), Vector3.UP, -_fwd[isg])
		TrackGen.box(prop, sp + Vector3(0, 1.3, 0), sbs, Vector3(0.08, 2.6, 0.08), Color(0.20, 0.21, 0.23))
		TrackGen.box(prop, sp + Vector3(0, 2.3, 0), sbs, Vector3(0.55, 0.75, 0.04), Color(0.10, 0.25, 0.60))
	# a few plane trees in the pavement, sparse
	var leaf: TrackGen.Buf = _buf("leaf")
	var last: float = -100.0
	for i in range(0, _n - 1):
		if _dist[i] - last < 9.0:
			continue
		last = _dist[i]
		if _dist[i] > 20.0 and _dist[i] < 120.0:
			continue
		for side in [-1.0, 1.0]:
			if _rng.randf() > 0.22:
				continue
			var lat: float = 14.0 + _rng.randf() * 1.5
			var pos: Vector3 = _pts[i] + _right(i) * side * lat
			pos.y = _gy(i, side, lat) - 0.05
			TrackGen.tree(prop, leaf, pos, 0.35 + _rng.randf() * 0.3, _rng, false)

func _container(pos: Vector3, f: Vector3, r: Vector3, col: Color) -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var bs: Basis = Basis(r, Vector3.UP, -f)
	TrackGen.box(prop, pos + Vector3(0, 1.3, 0), bs, Vector3(2.44, 2.6, 12.0), col)
	TrackGen.box(prop, pos + Vector3(0, 0.07, 0), bs, Vector3(2.5, 0.14, 12.1), col.darkened(0.45))
	TrackGen.box(prop, pos + Vector3(0, 2.57, 0), bs, Vector3(2.5, 0.14, 12.1), col.darkened(0.35))
	TrackGen.box(prop, pos + r * 1.23 - f * 3.0 + Vector3(0, 1.8, 0), bs, Vector3(0.03, 0.45, 2.2), col.lightened(0.45))
	TrackGen.box(prop, pos + f * 6.02 + Vector3(0, 1.3, 0), bs, Vector3(0.1, 2.3, 0.06), col.darkened(0.55))

func _container_block(i: int, side: float, lat0: float) -> void:
	var cols: Array = [
		Color(0.50, 0.12, 0.09), Color(0.10, 0.19, 0.38), Color(0.13, 0.30, 0.20), Color(0.62, 0.30, 0.08),
		Color(0.45, 0.46, 0.46), Color(0.72, 0.72, 0.70), Color(0.62, 0.48, 0.14), Color(0.34, 0.20, 0.12)]
	var ncol: int = 1 + int(_rng.randf() * 2.99)
	var along: int = 2
	for cx in range(ncol):
		var hgt: int = 1 + int(_rng.randf() * (2.99 if lat0 < 25.0 else 2.99))
		var lat: float = lat0 + float(cx) * 2.85 + 1.2
		var cc: Color = cols[int(_rng.randf() * 7.99)]
		for ca in range(along):
			var ccc: Color = cc if _rng.randf() < 0.6 else cols[int(_rng.randf() * 7.99)]
			for hk in range(hgt):
				var c: Color = ccc.lightened(_rng.randf() * 0.10 - 0.04)
				var pos: Vector3 = _pts[i] + _right(i) * side * lat + _fwd[i] * (float(ca) - 0.5) * 12.4
				pos.y = _gy(i, side, lat) + float(hk) * 2.6
				_container(pos, _fwd[i], _right(i), c)

func _yard_gantry(i: int, side: float, lat0: float, col: Color) -> void:
	# portal frame straddling the yard stacks. From the car this reads as a working port at any
	# distance, and it breaks the skyline, which a painted facade cannot do.
	var prop: TrackGen.Buf = _buf("prop")
	var f: Vector3 = _fwd[i]
	var r: Vector3 = _right(i) * side
	var bs: Basis = Basis(r, Vector3.UP, -f)
	var gy: float = _gy(i, side, lat0 + 6.5)
	var lt: Color = col.lightened(0.12)
	var dk: Color = col.darkened(0.3)
	for a in [-11.0, 11.0]:
		for b in [0.0, 13.0]:
			var lp: Vector3 = _pts[i] + r * (lat0 + b) + f * a
			lp.y = gy
			TrackGen.box(prop, lp + Vector3(0, 7.0, 0), bs, Vector3(1.1, 14.0, 1.1), col)
	for b2 in [0.0, 13.0]:
		var tp: Vector3 = _pts[i] + r * (lat0 + b2)
		tp.y = gy + 14.4
		TrackGen.box(prop, tp, bs, Vector3(23.0, 1.0, 1.4), lt)
	for a2 in [-11.0, 11.0]:
		var tp2: Vector3 = _pts[i] + r * (lat0 + 6.5) + f * a2
		tp2.y = gy + 14.4
		TrackGen.box(prop, tp2, bs, Vector3(1.2, 1.0, 14.0), lt)
	var tr: Vector3 = _pts[i] + r * (lat0 + 6.5)
	tr.y = gy + 13.1
	TrackGen.box(prop, tr, bs, Vector3(3.2, 1.6, 3.2), dk)
	TrackGen.box(prop, tr + Vector3(0, -1.9, 0), bs, Vector3(0.5, 2.2, 0.5), dk)
	TrackGen.box(prop, tr + Vector3(0, -3.2, 0), bs, Vector3(1.7, 0.9, 1.7), col.darkened(0.45))

func _warehouse(i: int, side: float, lat: float, w: float, dep: float, h: float, col: Color) -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var f: Vector3 = _fwd[i]
	var r: Vector3 = _right(i)
	var bs: Basis = Basis(r, Vector3.UP, -f)
	var pos: Vector3 = _pts[i] + r * side * lat
	pos.y = _gy(i, side, lat)
	TrackGen.box(prop, pos + Vector3(0, 0.6, 0), bs, Vector3(dep + 0.4, 1.2, w + 0.4), col.darkened(0.45))
	TrackGen.box(prop, pos + Vector3(0, h * 0.5 + 1.2, 0), bs, Vector3(dep, h, w), col)
	TrackGen.box(prop, pos + Vector3(0, h + 1.5, 0), bs, Vector3(dep + 0.5, 0.6, w + 0.5), col.darkened(0.3))
	TrackGen.box(prop, pos + Vector3(0, h + 2.2, 0), bs, Vector3(dep * 0.5, 1.0, w * 0.7), col.darkened(0.15))
	var nd: int = int(w / 9.0)
	for k in range(nd):
		var off: float = (float(k) - float(nd - 1) * 0.5) * 9.0
		var dp: Vector3 = pos - r * side * (dep * 0.5 + 0.06) + f * off
		TrackGen.box(prop, dp + Vector3(0, 2.8, 0), bs, Vector3(0.14, 3.6, 4.2), Color(0.20, 0.22, 0.25))
		TrackGen.box(prop, dp - r * side * 0.5 + Vector3(0, 4.9, 0), bs, Vector3(1.4, 0.18, 5.0), Color(0.16, 0.17, 0.19))
	for k2 in range(nd * 2):
		var off2: float = (float(k2) - float(nd * 2 - 1) * 0.5) * 4.5
		var wp: Vector3 = pos - r * side * (dep * 0.5 + 0.05) + f * off2
		TrackGen.box(_buf("win"), wp + Vector3(0, h * 0.8 + 1.2, 0), bs, Vector3(0.05, 0.9, 2.4), Color(1, 1, 1))
	# sign band across the facade and roof plant, so the shed reads as a working building
	TrackGen.box(prop, pos - r * side * (dep * 0.5 + 0.14) + Vector3(0, h + 0.95, 0), bs, Vector3(0.14, 1.5, w * 0.82), Color(0.12, 0.17, 0.26))
	TrackGen.box(prop, pos - r * side * (dep * 0.5 + 0.19) + Vector3(0, h + 1.55, 0), bs, Vector3(0.08, 0.2, w * 0.82), Color(0.86, 0.88, 0.90))
	for vk in range(2):
		var voff: float = (float(vk) - 0.5) * w * 0.5
		TrackGen.box(prop, pos + f * voff + Vector3(0, h + 3.0, 0), bs, Vector3(2.6, 1.0, 3.2), col.darkened(0.4))
		TrackGen.box(prop, pos + f * voff + Vector3(0, h + 3.6, 0), bs, Vector3(1.8, 0.4, 2.4), Color(0.52, 0.54, 0.56))
	# canopy row over the loading bays and three tall roof stacks: outline against the sky,
	# which is what a shed reads as from a car, unlike anything painted on the facade
	TrackGen.box(prop, pos - r * side * (dep * 0.5 + 1.7) + Vector3(0, 5.2, 0), bs, Vector3(3.6, 0.32, w * 0.94), col.darkened(0.25))
	for sk in range(3):
		var soff: float = (float(sk) - 1.0) * w * 0.28
		TrackGen.box(prop, pos + f * soff + Vector3(0, h + 4.4, 0), bs, Vector3(2.2, 3.4, 2.2), col.darkened(0.35))
		TrackGen.box(prop, pos + f * soff + Vector3(0, h + 6.2, 0), bs, Vector3(2.6, 0.3, 2.6), Color(0.44, 0.46, 0.48))

func _crane(i: int, side: float, col: Color) -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var f: Vector3 = _fwd[i]
	var rs: Vector3 = _right(i) * side
	var bs: Basis = Basis(rs, Vector3.UP, -f)
	var base: Vector3 = _pts[i]
	var gy: float = _gy(i, side, 46.0)
	var dk: Color = col.darkened(0.3)
	for lt in [41.0, 51.5]:
		for al in [-5.5, 5.5]:
			var lp: Vector3 = base + rs * lt + f * al
			lp.y = gy
			TrackGen.box(prop, lp + Vector3(0, 14.0, 0), bs, Vector3(1.2, 28.0, 1.2), col)
			TrackGen.box(prop, lp + Vector3(0, 0.4, 0), bs, Vector3(1.8, 0.8, 1.8), dk)
		var rp: Vector3 = base + rs * lt
		rp.y = gy
		TrackGen.box(prop, rp + Vector3(0, 0.1, 0), bs, Vector3(0.35, 0.2, 46.0), Color(0.16, 0.16, 0.17))
		TrackGen.box(prop, rp + Vector3(0, 27.0, 0), bs, Vector3(1.4, 1.6, 12.5), col)
		TrackGen.box(prop, rp + Vector3(0, 14.0, 0), bs, Vector3(0.7, 0.7, 12.0), dk)
	var top: Vector3 = base + rs * 46.0
	top.y = gy
	for al2 in [-5.5, 5.5]:
		TrackGen.box(prop, top + f * al2 + Vector3(0, 27.0, 0), bs, Vector3(10.5, 1.6, 1.4), col)
		TrackGen.box(prop, top + f * al2 + Vector3(0, 14.0, 0), bs, Vector3(10.5, 0.7, 0.7), dk)
	TrackGen.box(prop, top + Vector3(0, 30.5, 0), bs, Vector3(9.0, 3.4, 8.5), col.lightened(0.08))
	TrackGen.box(prop, top + Vector3(0, 32.4, 0), bs, Vector3(9.4, 0.3, 8.9), dk)
	TrackGen.box(prop, top + rs * 26.0 + Vector3(0, 30.0, 0), bs, Vector3(52.0, 1.7, 2.2), col)
	TrackGen.box(prop, top - rs * 9.0 + Vector3(0, 30.0, 0), bs, Vector3(18.0, 1.7, 2.2), col)
	TrackGen.box(prop, top + Vector3(0, 38.0, 0), bs, Vector3(1.0, 12.0, 1.0), col)
	var mast: Vector3 = top + Vector3(0, 44.0, 0)
	var tip: Vector3 = top + rs * 52.0 + Vector3(0, 30.0, 0)
	var tail: Vector3 = top - rs * 18.0 + Vector3(0, 30.0, 0)
	for tgt in [tip, tail]:
		var dv: Vector3 = tgt - mast
		var sb: Basis = Utils.basis_looking_at(dv.normalized())
		TrackGen.box(prop, (mast + tgt) * 0.5, sb, Vector3(0.3, 0.3, dv.length()), dk)
	TrackGen.box(prop, top + rs * 8.0 + Vector3(0, 27.4, 0), bs, Vector3(2.4, 4.0, 3.0), dk)

func _docks_dressing() -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var lamp: TrackGen.Buf = _buf("lamp")
	var line: TrackGen.Buf = _buf("line")
	var quay: float = -_inner
	# floodlight masts on the apron behind the barrier, alternating sides
	var dm: float = 0.0
	var ms: float = 1.0
	for i in range(0, _n - 1):
		if _dist[i] < dm:
			continue
		dm += 64.0
		ms = -ms
		var base: Vector3 = _pts[i] + _right(i) * ms * 15.0
		base.y = _gy(i, ms, 15.0)
		var bs: Basis = Basis(_right(i), Vector3.UP, -_fwd[i])
		TrackGen.box(prop, base + Vector3(0, 8.0, 0), bs, Vector3(0.45, 16.0, 0.45), Color(0.28, 0.30, 0.32))
		TrackGen.box(prop, base + Vector3(0, 16.2, 0) - _right(i) * ms * 0.8, bs, Vector3(2.6, 0.2, 0.5), Color(0.22, 0.23, 0.25))
		for hk in [-0.9, 0.0, 0.9]:
			TrackGen.box(lamp, base + Vector3(0, 16.0, 0) - _right(i) * ms * 1.5 + _fwd[i] * hk, bs, Vector3(0.7, 0.2, 0.5), Color(1, 1, 1))
	# hazard dashes between kerb and barrier, bollards along the quay edge
	var dh: float = 0.0
	for i in range(0, _n - 1):
		if _dist[i] < dh:
			continue
		dh += 6.0
		for sd in [-1.0, 1.0]:
			var hp: Vector3 = _pts[i] + _right(i) * sd * 11.6
			hp.y = _gy(i, sd, 11.6)
			TrackGen.rect(line, hp, _fwd[i], _right(i), 1.5, 0.12, 0.012, Color(0.80, 0.62, 0.06))
	var db: float = 0.0
	for i in range(0, _n - 1):
		if _dist[i] < db:
			continue
		db += 12.0
		var bp: Vector3 = _pts[i] + _right(i) * quay * 55.4
		bp.y = _gy(i, quay, 55.4)
		var bbs: Basis = Basis(_right(i), Vector3.UP, -_fwd[i])
		TrackGen.box(prop, bp + Vector3(0, 0.35, 0), bbs, Vector3(0.5, 0.7, 0.5), Color(0.16, 0.16, 0.17))
		TrackGen.box(prop, bp + Vector3(0, 0.74, 0), bbs, Vector3(0.6, 0.12, 0.6), Color(0.75, 0.58, 0.06))
	# container stacks, two rows on each side, with gaps and lanes between blocks
	var dc: float = 30.0
	while dc < _len - 40.0:
		var ic: int = int(dc / STEP) % (_n - 1)
		dc += 36.0
		for sd2 in [-1.0, 1.0]:
			if _corner[ic] or (_dist[ic] > 10.0 and _dist[ic] < 90.0):
				continue
			if _rng.randf() < 0.55:
				_container_block(ic, sd2, 20.0)
			if _rng.randf() < 0.40:
				_container_block(ic, sd2, 33.0)
	# warehouses on the yard side, set well back
	var dw: float = 120.0
	var wk: int = 0
	var wcols: Array = [Color(0.52, 0.55, 0.58), Color(0.62, 0.60, 0.54), Color(0.40, 0.46, 0.52), Color(0.56, 0.42, 0.36)]
	while dw < _len - 100.0:
		var iw: int = int(dw / STEP) % (_n - 1)
		var wl: float = 62.0 + _rng.randf() * 8.0
		_warehouse(iw, _inner, wl + 16.0, 50.0 + _rng.randf() * 36.0, 30.0, 11.0 + _rng.randf() * 4.0, wcols[wk % wcols.size()])
		wk += 1
		dw += 130.0 + _rng.randf() * 40.0
	# ship-to-shore cranes along the quay
	var csites: Array = [250.0, 620.0, 980.0, 1450.0, 1860.0, 2200.0]
	var ccols: Array = [Color(0.62, 0.66, 0.70), Color(0.74, 0.30, 0.14)]
	for k in range(csites.size()):
		var icr: int = int(csites[k] / STEP) % (_n - 1)
		_crane(icr, quay, ccols[k % 2])
	_scatter_puddles()
	# last, so the existing port layout keeps its random draws: a few stacks right behind the
	# barrier, where the race camera passes them instead of reading them as distant scenery
	var dn: float = 55.0
	while dn < _len - 60.0:
		var inn: int = int(dn / STEP) % (_n - 1)
		dn += 84.0 + _rng.randf() * 44.0
		if _corner[inn]:
			continue
		if _rng.randf() < 0.78:
			_container_block(inn, _inner, 17.0)
			if _rng.randf() < 0.55:
				_container_block(inn, _inner, 25.0)
	# gantry cranes over the yard stacks, where the race camera passes them
	for gs in [50.0, 660.0]:
		var ig: int = int(gs / STEP) % (_n - 1)
		if not _corner[ig]:
			_yard_gantry(ig, _inner, 17.0, Color(0.20, 0.22, 0.25))
	# apron: drums and crates by the barrier plus painted yard lines, so the grey plane
	# between the barrier and the stacks is not blank
	var dd: float = 40.0
	while dd < _len - 40.0:
		var idd: int = int(dd / STEP) % (_n - 1)
		dd += 21.0 + _rng.randf() * 27.0
		if _corner[idd]:
			continue
		var sd3: float = _inner if _rng.randf() < 0.6 else -_inner
		var latd: float = 13.1 + _rng.randf() * 2.2
		var dbs: Basis = Basis(_right(idd), Vector3.UP, -_fwd[idd])
		var cnt: int = 2 + int(_rng.randf() * 4.0)
		for k in range(cnt):
			var dp2: Vector3 = _pts[idd] + _right(idd) * sd3 * latd + _fwd[idd] * (float(k) * 0.95 - 1.4)
			dp2.y = _gy(idd, sd3, latd)
			var dcol: Color = [Color(0.30, 0.34, 0.24), Color(0.46, 0.28, 0.16), Color(0.22, 0.30, 0.40)][k % 3]
			TrackGen.box(prop, dp2 + Vector3(0, 0.45, 0), dbs, Vector3(0.85, 0.9, 0.85), dcol)
	var dl: float = 30.0
	while dl < _len - 40.0:
		var idl: int = int(dl / STEP) % (_n - 1)
		dl += 34.0
		if _corner[idl]:
			continue
		var lb: Vector3 = _pts[idl] + _right(idl) * _inner * 17.0
		lb.y = _gy(idl, _inner, 17.0) + 0.02
		TrackGen.rect(line, lb, _fwd[idl], _right(idl), 13.0, 0.14, 0.012, Color(0.76, 0.76, 0.72))

func _snow_dressing() -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var leaf: TrackGen.Buf = _buf("leaf")
	var last: float = -100.0
	for i in range(0, _n - 1):
		if _dist[i] - last < 5.0:
			continue
		last = _dist[i]
		if _dist[i] > 20.0 and _dist[i] < 120.0:
			continue
		for side in [-1.0, 1.0]:
			if _rng.randf() > 0.65:
				continue
			var lat: float = 15.5 + _rng.randf() * _rng.randf() * 48.0
			var pos: Vector3 = _pts[i] + _right(i) * side * lat
			pos.y = _gy(i, side, lat) - 0.1
			_conifer(prop, pos, 0.9 + _rng.randf() * 0.9)
	# marker posts (orange and black) along the road edge for the plough
	var d: float = 30.0
	for i in range(0, _n - 1):
		if _dist[i] < d:
			continue
		d += 40.0
		var bs: Basis = Basis(_right(i), Vector3.UP, -_fwd[i])
		for side2 in [-1.0, 1.0]:
			var base: Vector3 = _pts[i] + _right(i) * side2 * 12.2
			base.y = _gy(i, side2, 12.2)
			TrackGen.box(prop, base + Vector3(0, 1.1, 0), bs, Vector3(0.1, 2.2, 0.1), Color(0.10, 0.10, 0.11))
			TrackGen.box(prop, base + Vector3(0, 1.9, 0), bs, Vector3(0.11, 0.5, 0.11), Color(0.92, 0.45, 0.10))

func _desert_dressing() -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var leaf: TrackGen.Buf = _buf("leaf")
	var last: float = -100.0
	for i in range(0, _n - 1):
		if _dist[i] - last < 4.0:
			continue
		last = _dist[i]
		if _dist[i] > 20.0 and _dist[i] < 120.0:
			continue
		for side in [-1.0, 1.0]:
			var r: float = _rng.randf()
			if r < 0.30:
				var lat: float = 14.5 + _rng.randf() * 14.0
				var pos: Vector3 = _pts[i] + _right(i) * side * lat
				pos.y = _gy(i, side, lat) + 0.1
				var rad: float = 0.5 + _rng.randf() * _rng.randf() * 2.4
				var rc: Color = Color(0.50 + _rng.randf() * 0.12, 0.34 + _rng.randf() * 0.08, 0.24, 1.0)
				TrackGen._blob(prop, pos, rad, rc, _rng)
			elif r < 0.60:
				var lat2: float = 15.0 + _rng.randf() * 18.0
				var pos2: Vector3 = _pts[i] + _right(i) * side * lat2
				pos2.y = _gy(i, side, lat2) - 0.05
				TrackGen.tree(prop, leaf, pos2, 0.22 + _rng.randf() * 0.25, _rng, false)
	# power poles along the inside, every 60 m
	var d: float = 130.0
	for i in range(0, _n - 1):
		if _dist[i] < d:
			continue
		d += 60.0
		var side2: float = _inner
		var rr: Vector3 = _right(i)
		var bs: Basis = Basis(rr, Vector3.UP, -_fwd[i])
		var base: Vector3 = _pts[i] + rr * side2 * 16.0
		base.y = _gy(i, side2, 16.0)
		TrackGen.box(prop, base + Vector3(0, 5.0, 0), bs, Vector3(0.28, 10.0, 0.28), Color(0.30, 0.22, 0.16))
		TrackGen.box(prop, base + Vector3(0, 9.3, 0), bs, Vector3(2.6, 0.14, 0.14), Color(0.28, 0.20, 0.15))

func _house(pos: Vector3, f: Vector3, r: Vector3, w: float, d: float, h: float, wall: Color, roof: Color) -> void:
	var prop: TrackGen.Buf = _buf("prop")
	var bs: Basis = Basis(r, Vector3.UP, -f)
	TrackGen.box(prop, pos + Vector3(0, h * 0.5, 0), bs, Vector3(w, h, d), wall)
	# hip roof
	var rt: float = 2.2
	var c: Vector3 = pos + Vector3(0, h + rt, 0)
	var corners: Array = [pos + Vector3(0, h, 0) + r * (w * 0.55) + f * (d * 0.55), pos + Vector3(0, h, 0) - r * (w * 0.55) + f * (d * 0.55), pos + Vector3(0, h, 0) - r * (w * 0.55) - f * (d * 0.55), pos + Vector3(0, h, 0) + r * (w * 0.55) - f * (d * 0.55)]
	for k in range(4):
		var a: Vector3 = corners[k]
		var b: Vector3 = corners[(k + 1) % 4]
		var rc: Color = roof if k % 2 == 0 else roof.darkened(0.12)
		prop.tri(a, b, c, Vector2(), Vector2(), Vector2(), rc)
		prop.tri(b, a, c, Vector2(), Vector2(), Vector2(), rc)
	for wi in range(3):
		var wp: Vector3 = pos - f * (d * 0.5 + 0.03) + r * ((float(wi) - 1.0) * w * 0.28) + Vector3(0, h * 0.55, 0)
		TrackGen.box(prop, wp, bs, Vector3(w * 0.14, h * 0.28, 0.08), Color(0.12, 0.14, 0.17))

func _tower(pos: Vector3, f: Vector3, r: Vector3, w: float, d: float, h: float, facade: Color) -> void:
	# city tower: flat-roofed slab, some floors lit with warm window bands on every face
	var prop: TrackGen.Buf = _buf("prop")
	var win: TrackGen.Buf = _buf("win")
	var bs: Basis = Basis(r, Vector3.UP, -f)
	# plinth: base course so the facade meets the ground instead of floating on the plane
	TrackGen.box(prop, pos + Vector3(0, 0.75, 0), bs, Vector3(w + 0.8, 1.5, d + 0.8), facade.darkened(0.45))
	TrackGen.box(prop, pos + Vector3(0, h * 0.5 + 1.5, 0), bs, Vector3(w, h, d), facade)
	TrackGen.box(prop, pos + Vector3(0, h + 1.8, 0), bs, Vector3(w * 0.4, 0.6, d * 0.4), facade.darkened(0.3))
	var floors: int = int(h / 3.2)
	for fl in range(1, floors):
		if _rng.randf() > 0.65:
			continue
		var y: float = float(fl) * 3.2 + 1.9
		var band_h: float = 0.9
		for face in range(4):
			if _rng.randf() > (0.8 if face < 2 else 0.45):
				continue
			var fw: float = w if face < 2 else d
			var off: Vector3 = (f * (d * 0.5 + 0.06)) if face == 0 else (-f * (d * 0.5 + 0.06) if face == 1 else (r * (w * 0.5 + 0.06) if face == 2 else -r * (w * 0.5 + 0.06)))
			var fb: Basis = bs if face < 2 else Basis(r, Vector3.UP, -f).rotated(Vector3.UP, PI * 0.5)
			for seg in range(3):
				if _rng.randf() > 0.75:
					continue
				var sc: Vector3 = fb.x * (float(seg) - 1.0) * fw * 0.30
				TrackGen.box(win, pos + off + sc + Vector3(0, y, 0), fb, Vector3(fw * 0.24, band_h, 0.05), Color(1, 1, 1))

func _towers() -> void:
	var facades: Array = [
		Color(0.42, 0.44, 0.48), Color(0.36, 0.38, 0.44), Color(0.50, 0.47, 0.42),
		Color(0.30, 0.33, 0.38), Color(0.46, 0.42, 0.38), Color(0.28, 0.30, 0.34)]
	var d: float = 40.0
	var k: int = 0
	while d < _len - 40.0:
		var i: int = int(d / STEP) % (_n - 1)
		for side in [-1.0, 1.0]:
			if _rng.randf() > 0.88:
				continue
			var w: float = 13.0 + _rng.randf() * 9.0
			var dep: float = 10.0 + _rng.randf() * 6.0
			# street wall: nearly every tower stands on the sidewalk edge; a few
			# set back inside the block so the skyline has depth
			var lat: float
			if _rng.randf() < 0.85:
				lat = 17.6 + dep * 0.5 + _rng.randf() * 1.5
			else:
				lat = 30.0 + _rng.randf() * 22.0
			var pos: Vector3 = _pts[i] + _right(i) * side * lat
			pos.y = _gy(i, side, lat) - 0.15
			var h: float = 16.0 + _rng.randf() * _rng.randf() * 34.0
			_tower(pos, _fwd[i], _right(i), w, dep, h, facades[k % facades.size()])
			k += 1
		d += 26.0 + _rng.randf() * 10.0

func _buildings() -> void:
	if theme == "docks":
		return
	if theme == "rainy":
		_towers()
		return
	if theme == "desert" or theme == "snowy":
		return
	var out_side: float = _inner
	var sites: Array = [160.0, 420.0, 700.0, 1010.0, 1330.0, 1700.0, 2050.0]
	for k in range(sites.size()):
		var i: int = int(sites[k] / STEP) % (_n - 1)
		var lat: float = 34.0 + float(k % 3) * 9.0
		var pos: Vector3 = _pts[i] + _right(i) * out_side * lat
		pos.y = _gy(i, out_side, lat) - 0.3
		var f: Vector3 = _fwd[i]
		var r: Vector3 = _right(i)
		_house(pos, f, r, 12.0 + float(k % 2) * 4.0, 9.0, 5.5 + float(k % 3), Color(0.93, 0.90, 0.84), Color(0.70, 0.34, 0.20))

# ---------------------------------------------------------------------------
# assemble
# ---------------------------------------------------------------------------
func _assemble() -> void:
	var root: Spatial = Spatial.new()
	root.name = "ThemedGeometry"
	add_child(root)
	var faces: PoolVector3Array = PoolVector3Array()
	var tris: int = 0
	for key in _B.keys():
		var bf: TrackGen.Buf = _B[key]
		if bf.v.size() == 0 or not _M.has(key):
			continue
		var mi: MeshInstance = bf.mesh(_M[key])
		if key == "line" or key == "leaf":
			mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		tris += bf.v.size() / 3
		if key in _ground_keys:
			if _nocol.has(key):
				# PoolVector3Array has no subarray() in Godot 3, so copy the collidable runs vertex by vertex
				var vi: int = 0
				var vn: int = bf.v.size()
				for r in _nocol[key]:
					var rs: int = int(r.x)
					while vi < rs:
						faces.append(bf.v[vi])
						vi += 1
					vi = int(r.y)
				while vi < vn:
					faces.append(bf.v[vi])
					vi += 1
			else:
				faces.append_array(bf.v)
	faces.append_array(_col.v)
	var sb: StaticBody = StaticBody.new()
	sb.name = "TrackCollision"
	var cs: CollisionShape = CollisionShape.new()
	var shape: ConcavePolygonShape = ConcavePolygonShape.new()
	shape.set_faces(faces)
	shape.set("backface_collision", true)
	cs.shape = shape
	sb.add_child(cs)
	add_child(sb)
	if _M.has("water"):
		var wm: MeshInstance = MeshInstance.new()
		var pm: PlaneMesh = PlaneMesh.new()
		pm.size = Vector2(6000, 6000)
		wm.mesh = pm
		wm.material_override = _M["water"]
		wm.translation = Vector3(300, -12.5, -150)
		wm.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(wm)
	if _M.has("floor"):
		var fm: MeshInstance = MeshInstance.new()
		var fp: PlaneMesh = PlaneMesh.new()
		fp.size = Vector2(6000, 6000)
		fm.mesh = fp
		fm.material_override = _M["floor"]
		fm.translation = Vector3(300, -3.0, -150)
		fm.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(fm)
	print("[Themed:", theme, "] lap_len=", _len, " tris=", tris, " collision_tris=", faces.size() / 3, " inner_side=", _inner)
