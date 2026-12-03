class_name CombatProjectile
extends Area

var powerup_id: String = "rapid_bolts"
var owner_car: Node = null
var target_car: Node = null
var velocity: Vector3 = Vector3.ZERO
var lifetime: float = 4.5
var damage: float = 35.0
var age: float = 0.0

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
	# Palette trail: orange for homing bolts, gold for the rest, red for mines.
	# Kept mesh-based (no per-projectile texture) so the headless GUT run stays clean.
	var col: Color = Color("#D4AF37")
	if powerup_id == "homing_triple":
		col = Color("#E8761A")
	elif powerup_id == "mine":
		col = Color("#D42A1E")
	var p: CPUParticles = CPUParticles.new()
	p.amount = int(max(8, Settings.get_particle_budget() / 2))
	p.lifetime = 0.22
	p.direction = Vector3(0.0, 0.0, 1.0)
	p.spread = 14.0
	p.initial_velocity = 1.5
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(0, 0, 0, 1))
	p.color_ramp = ramp
	var m: CubeMesh = CubeMesh.new()
	m.size = Vector3(0.30, 0.30, 0.30)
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
