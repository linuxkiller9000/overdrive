class_name VehicleFX
extends Spatial

var sparks: CPUParticles
var tire_smoke: CPUParticles
var tire_smoke_r: CPUParticles
var exhaust_flames: CPUParticles
var nitro_streaks: CPUParticles
var shield_bubble: MeshInstance
var shield_rim: MeshInstance
var repair_glow: CPUParticles
var boom_a: CPUParticles
var boom_b: CPUParticles
var _pulse_t: float = 0.0
var skid_geo: ImmediateGeometry
var _skid_points: Array = []
var _prev_nitro_state: int = NitroSystem.State.IDLE
var _flash_rect: ColorRect = null
const MAX_SKID_POINTS: int = 96
const BASE_EXHAUST_VEL: float = 12.0
# World FX stay inside the six-colour palette.
const COL_SPARK: Color = Color("#D4AF37")    # gold
const COL_FLAME: Color = Color("#E8761A")    # orange
const COL_NITRO: Color = Color("#1E5AC8")    # blue
const COL_SMOKE: Color = Color(0.88, 0.89, 0.91, 0.32)   # white
const COL_BOOM: Color = Color("#D42A1E")     # red

func _ready() -> void:
	sparks = _make_particles(COL_SPARK, 0.35, 10.0)
	tire_smoke = _make_smoke_particles()
	tire_smoke.translation = Vector3(-0.90, 0.25, 1.38)
	tire_smoke_r = _make_smoke_particles()
	tire_smoke_r.translation = Vector3(0.90, 0.25, 1.38)
	exhaust_flames = _make_particles(COL_FLAME, 0.18, BASE_EXHAUST_VEL)
	exhaust_flames.spread = 16.0
	exhaust_flames.translation = Vector3(0.0, 0.35, 2.25)
	nitro_streaks = _make_particles(COL_NITRO, 0.30, 6.0)
	nitro_streaks.spread = 14.0
	nitro_streaks.direction = Vector3(0.0, 0.05, 1.0)
	nitro_streaks.mesh.size = Vector3(0.05, 0.05, 0.7)
	nitro_streaks.translation = Vector3(0.0, 0.55, 2.35)
	_shield_build()
	repair_glow = _make_burst(COL_SPARK, 30, 4.0, Vector3(0.0, 1.0, 0.0), 45.0, Vector3(0.0, 2.0, 0.0), 1.2, Vector3(0.07, 0.07, 0.07))
	boom_a = _make_burst(COL_FLAME, 26, 8.0, Vector3(0.0, 0.5, 0.0), 100.0, Vector3(0.0, -5.0, 0.0), 0.7, Vector3(0.18, 0.18, 0.18))
	boom_b = _make_burst(COL_BOOM, 18, 6.0, Vector3(0.0, 0.7, 0.0), 150.0, Vector3(0.0, -4.0, 0.0), 0.9, Vector3(0.12, 0.12, 0.12))

	skid_geo = ImmediateGeometry.new()
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.albedo_color = Color(0.05, 0.05, 0.07, 0.65)
	mat.flags_transparent = true
	skid_geo.material_override = mat
	skid_geo.set_as_toplevel(true)
	add_child(skid_geo)

	var parent_car = get_parent()
	if parent_car != null and parent_car.get("is_player") == true:
		var cl: CanvasLayer = CanvasLayer.new()
		cl.layer = 45
		_flash_rect = ColorRect.new()
		_flash_rect.anchor_right = 1.0
		_flash_rect.anchor_bottom = 1.0
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
		cl.add_child(_flash_rect)
		add_child(cl)

	apply_quality_budget()

func _process(delta: float) -> void:
	if _flash_rect != null and _flash_rect.color.a > 0.001:
		_flash_rect.color.a = max(0.0, _flash_rect.color.a - delta * 1.8)
	if shield_bubble != null and shield_bubble.visible:
		_pulse_t += delta * 5.0
		var s: float = 1.0 + 0.035 * sin(_pulse_t)
		shield_bubble.scale = Vector3(s, s, s)
		shield_rim.scale = Vector3(s, s, s)

func apply_quality_budget() -> void:
	var budget: int = Settings.get_particle_budget()
	sparks.amount = max(8, budget / 2)
	tire_smoke.amount = max(8, budget / 2)
	tire_smoke_r.amount = max(8, budget / 2)
	exhaust_flames.amount = max(8, budget / 2)
	nitro_streaks.amount = max(8, budget / 2)

func _make_smoke_particles() -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.lifetime = 0.9
	p.initial_velocity = 2.2
	p.direction = Vector3(0.0, 0.2, 1.0)
	p.spread = 28.0
	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = scale_curve
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = Vector3(0.35, 0.35, 0.35)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(0.88, 0.89, 0.91, 0.28)
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	return p

func _make_particles(col: Color, lifetime_s: float, vel: float) -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.lifetime = lifetime_s
	p.initial_velocity = vel
	p.direction = Vector3(0.0, 0.2, 1.0)
	p.spread = 28.0
	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(0.55, 0.7))
	scale_curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = scale_curve
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = Vector3(0.10, 0.10, 0.22)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(col.r, col.g, col.b, 0.9)
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	return p

func _shield_build() -> void:
	var smat: SpatialMaterial = SpatialMaterial.new()
	smat.flags_unshaded = true
	smat.flags_transparent = true
	smat.params_cull_mode = SpatialMaterial.CULL_BACK
	smat.albedo_color = Color(0.12, 0.35, 0.78, 0.04)
	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 2.35
	smesh.height = 4.7
	shield_bubble = MeshInstance.new()
	shield_bubble.mesh = smesh
	shield_bubble.material_override = smat
	shield_bubble.translation = Vector3(0.0, 0.7, 0.0)
	shield_bubble.visible = false
	add_child(shield_bubble)
	var rmat: SpatialMaterial = SpatialMaterial.new()
	rmat.flags_unshaded = true
	rmat.flags_transparent = true
	rmat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	rmat.albedo_color = Color(0.12, 0.35, 0.78, 0.09)
	var rmesh: SphereMesh = SphereMesh.new()
	rmesh.radius = 2.38
	rmesh.height = 4.76
	rmesh.radial_segments = 12
	rmesh.rings = 6
	shield_rim = MeshInstance.new()
	shield_rim.mesh = rmesh
	shield_rim.material_override = rmat
	shield_rim.translation = Vector3(0.0, 0.7, 0.0)
	shield_rim.visible = false
	add_child(shield_rim)

func _make_burst(col: Color, n: int, vel: float, dir: Vector3, spread_deg: float, grav: Vector3, life: float, cube: Vector3) -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = n
	p.lifetime = life
	p.initial_velocity = vel
	p.direction = dir
	p.spread = spread_deg
	p.gravity = grav
	p.emission_shape = CPUParticles.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.1))
	p.scale_amount_curve = scale_curve
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = cube
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(col.r, col.g, col.b, 0.9)
	mesh.material = mat
	p.mesh = mesh
	p.translation = Vector3(0.0, 0.6, 0.3)
	add_child(p)
	return p

func update_fx(is_drifting: bool, nitro_state: int, rear_pos: Vector3, shield_active: bool = false) -> void:
	shield_bubble.visible = shield_active
	shield_rim.visible = shield_active
	tire_smoke.emitting = is_drifting
	tire_smoke_r.emitting = is_drifting
	exhaust_flames.emitting = (nitro_state != NitroSystem.State.IDLE)
	if nitro_state == NitroSystem.State.SHOCKWAVE:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 2.2
	elif nitro_state == NitroSystem.State.PERFECT:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 1.6
	elif nitro_state == NitroSystem.State.NORMAL:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 1.0
	if _flash_rect != null and nitro_state != NitroSystem.State.IDLE and _prev_nitro_state == NitroSystem.State.IDLE:
		_flash_rect.color.a = 0.28
	_prev_nitro_state = nitro_state
	nitro_streaks.emitting = (nitro_state == NitroSystem.State.PERFECT or nitro_state == NitroSystem.State.SHOCKWAVE)
	if is_drifting:
		_push_skid_point(rear_pos)

func trigger_sparks(local_pos: Vector3) -> void:
	sparks.translation = local_pos
	sparks.restart()
	sparks.emitting = true

func trigger_repair() -> void:
	repair_glow.restart()

func trigger_explosion() -> void:
	boom_a.restart()
	boom_b.restart()
	trigger_sparks(Vector3(0.0, 0.6, 0.0))

func _push_skid_point(world_pos: Vector3) -> void:
	_skid_points.append(world_pos)
	if _skid_points.size() > MAX_SKID_POINTS:
		_skid_points.pop_front()
	skid_geo.clear()
	if _skid_points.size() < 2:
		return
	skid_geo.begin(Mesh.PRIMITIVE_LINE_STRIP)
	for pt in _skid_points:
		skid_geo.add_vertex(pt + Vector3(0.0, 0.04, 0.0))
	skid_geo.end()
