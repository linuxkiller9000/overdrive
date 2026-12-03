class_name CombatProjectile
extends Area

var powerup_id: String = "rapid_bolts"
var owner_car: Node = null
var target_car: Node = null
var velocity: Vector3 = Vector3.ZERO
var lifetime: float = 4.5
var damage: float = 35.0
var age: float = 0.0

var _body: Spatial = null
var _core: MeshInstance = null
var _glow: MeshInstance = null

func _stick_to_ground() -> void:
	var ss: PhysicsDirectSpaceState = get_world().direct_space_state
	var o: Vector3 = global_transform.origin
	var hit: Dictionary = ss.intersect_ray(o + Vector3.UP * 3.0, o + Vector3.DOWN * 6.0, [], 1)
	if not hit.empty():
		global_transform.origin.y = hit["position"].y + 0.35

func _ready() -> void:
	connect("body_entered", self, "_on_body_entered")
	var cs: CollisionShape = CollisionShape.new()
	var sp: SphereShape = SphereShape.new()
	sp.radius = 1.1
	cs.shape = sp
	add_child(cs)

	if powerup_id == "mine":
		lifetime = 20.0
	# Palette look: a white-hot core inside a soft palette glow, plus a short trail.
	# Everything is mesh-based (no per-projectile texture) so the headless GUT run
	# stays clean under the dummy rasterizer.
	var col: Color = Color("#D4AF37")
	if powerup_id == "homing_triple":
		col = Color("#E8761A")
	elif powerup_id == "mine":
		col = Color("#D42A1E")

	_body = Spatial.new()
	add_child(_body)

	# Thin glowing rod along the flight path, with a white-hot head at the front.
	# GLES2 has no bloom, so the shape has to carry the read: rod + head + halo.
	var rod: MeshInstance = MeshInstance.new()
	var rod_mesh: CylinderMesh = CylinderMesh.new()
	rod_mesh.top_radius = 0.07
	rod_mesh.bottom_radius = 0.07
	rod_mesh.height = 2.2
	rod_mesh.radial_segments = 6
	rod.mesh = rod_mesh
	rod.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var rod_mat: SpatialMaterial = SpatialMaterial.new()
	rod_mat.flags_unshaded = true
	rod_mat.flags_transparent = true
	rod_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	rod_mat.albedo_color = Color(col.r, col.g, col.b, 0.75)
	rod.material_override = rod_mat
	_body.add_child(rod)

	_core = MeshInstance.new()
	var core_mesh: SphereMesh = SphereMesh.new()
	core_mesh.radius = 0.16
	core_mesh.height = 0.32
	_core.mesh = core_mesh
	var core_mat: SpatialMaterial = SpatialMaterial.new()
	core_mat.flags_unshaded = true
	core_mat.flags_transparent = true
	core_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	core_mat.albedo_color = Color(1.0, 0.98, 0.92, 1.0).linear_interpolate(col, 0.18)
	_core.material_override = core_mat
	_body.add_child(_core)

	_glow = MeshInstance.new()
	var glow_mesh: SphereMesh = SphereMesh.new()
	glow_mesh.radius = 0.30
	glow_mesh.height = 0.60
	_glow.mesh = glow_mesh
	var glow_mat: SpatialMaterial = SpatialMaterial.new()
	glow_mat.flags_unshaded = true
	glow_mat.flags_transparent = true
	glow_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	glow_mat.albedo_color = Color(col.r, col.g, col.b, 0.16)
	_glow.material_override = glow_mat
	_body.add_child(_glow)

	if powerup_id == "mine":
		# A mine is not a bolt: flat red disc on the tarmac with a pulsing core.
		rod.visible = false
		_core.translation = Vector3(0.0, 0.15, 0.0)
		_glow.translation = Vector3(0.0, 0.12, 0.0)
		_glow.scale = Vector3(1.6, 0.35, 1.6)
	else:
		_core.translation = Vector3(0.0, 0.0, -1.05)

	var p: CPUParticles = CPUParticles.new()
	p.amount = int(max(8, Settings.get_particle_budget() / 2))
	p.lifetime = 0.26
	p.direction = Vector3(0.0, 0.0, 1.0)
	p.spread = 8.0
	p.initial_velocity = 2.1
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(col.r, col.g, col.b, 1.0))
	ramp.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = ramp
	var m: CubeMesh = CubeMesh.new()
	m.size = Vector3(0.14, 0.14, 0.14)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.albedo_color = col
	m.material = mat
	p.mesh = m
	add_child(p)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	age += delta
	if powerup_id == "mine":
		velocity *= max(0.0, 1.0 - 2.2 * delta)
		_stick_to_ground()
	if lifetime <= 0.0:
		queue_free()
		return
	if target_car != null and is_instance_valid(target_car) and powerup_id in ["homing_triple", "leader_strike"]:
		var dir: Vector3 = (target_car.global_transform.origin - global_transform.origin).normalized()
		velocity = velocity.linear_interpolate(dir * velocity.length(), clamp(delta * 5.0, 0.0, 1.0))
	global_transform.origin += velocity * delta
	if _body != null:
		if powerup_id == "mine":
			var pulse: float = 1.0 + 0.18 * sin(age * 9.0)
			_glow.scale = Vector3(1.6 * pulse, 0.35, 1.6 * pulse)
		elif velocity.length_squared() > 0.04:
			_body.look_at(global_transform.origin + velocity, Vector3.UP)

func _on_body_entered(body: Node) -> void:
	if powerup_id == "mine" and age < 0.6:
		return
	if body != null and body.get("is_wrecked") == true:
		return
	if body != null and body.has_method("take_combat_hit") and body != owner_car:
		var victim: Node = body
		Events.emit_signal("powerup_hit", owner_car, victim, powerup_id)
		victim.take_combat_hit(owner_car, damage, powerup_id)
		queue_free()
