class_name VehicleFX
extends Spatial

var sparks: CPUParticles
var tire_smoke: CPUParticles
var exhaust_flames: CPUParticles
var nitro_streaks: CPUParticles
var skid_geo: ImmediateGeometry
var _skid_points: Array = []
const MAX_SKID_POINTS: int = 96

func _ready() -> void:
	sparks = _make_particles(Color("#FFB800"), 0.35, 10.0)
	tire_smoke = _make_particles(Color(0.82, 0.85, 0.92, 0.45), 0.55, 2.2)
	exhaust_flames = _make_particles(Color("#00E5FF"), 0.18, 12.0)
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
	apply_quality_budget()

func apply_quality_budget() -> void:
	var budget: int = Settings.get_particle_budget()
	sparks.amount = max(8, budget / 2)
	tire_smoke.amount = max(8, budget / 2)
	exhaust_flames.amount = max(8, budget / 2)
	nitro_streaks.amount = max(8, budget / 2)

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
	exhaust_flames.emitting = (nitro_state != NitroSystem.State.IDLE)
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
