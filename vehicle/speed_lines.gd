class_name SpeedLines
extends Spatial

var _particles: CPUParticles = null

func _ready() -> void:
	var budget: int = Settings.get_particle_budget()
	if budget <= 0:
		return
	_particles = CPUParticles.new()
	_particles.emitting = false
	_particles.local_coords = true
	_particles.amount = max(12, budget)
	_particles.lifetime = 0.35
	_particles.emission_shape = CPUParticles.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 6.0
	_particles.direction = Vector3(0.0, 0.0, -1.0)
	_particles.spread = 0.0
	_particles.gravity = Vector3.ZERO
	_particles.initial_velocity = 0.0
	_particles.linear_accel = -45.0

	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = Vector3(0.025, 0.025, 1.8)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.albedo_color = Color(0.85, 0.95, 1.0, 0.25)
	mesh.material = mat
	_particles.mesh = mesh
	add_child(_particles)

func set_active(active: bool) -> void:
	if _particles != null:
		_particles.emitting = active
