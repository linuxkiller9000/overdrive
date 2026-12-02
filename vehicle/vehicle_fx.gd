class_name VehicleFX
extends Spatial

var sparks: CPUParticles
var tire_smoke: CPUParticles
var tire_smoke_r: CPUParticles
var exhaust_flames: CPUParticles
var nitro_streaks: CPUParticles
var skid_geo: ImmediateGeometry
var _skid_points: Array = []
var _prev_nitro_state: int = NitroSystem.State.IDLE
var _flash_rect: ColorRect = null
const MAX_SKID_POINTS: int = 96
const BASE_EXHAUST_VEL: float = 12.0

func _ready() -> void:
	sparks = _make_particles(Color("#FFB800"), 0.35, 10.0)
	tire_smoke = _make_smoke_particles()
	tire_smoke.translation = Vector3(-0.90, 0.25, 1.38)
	tire_smoke_r = _make_smoke_particles()
	tire_smoke_r.translation = Vector3(0.90, 0.25, 1.38)
	exhaust_flames = _make_particles(Color("#00E5FF"), 0.18, BASE_EXHAUST_VEL)
	exhaust_flames.translation = Vector3(0.0, 0.35, 2.25)
	nitro_streaks = _make_particles(Color("#FF2E88"), 0.25, 18.0)
	nitro_streaks.translation = Vector3(0.0, 0.55, 2.35)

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
	mesh.size = Vector3(0.5, 0.5, 0.5)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(0.65, 0.68, 0.75, 0.35)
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
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = Vector3(0.12, 0.12, 0.24)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.albedo_color = col
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	return p

func update_fx(is_drifting: bool, nitro_state: int, rear_pos: Vector3) -> void:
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
