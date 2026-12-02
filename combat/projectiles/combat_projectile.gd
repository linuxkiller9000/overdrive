class_name CombatProjectile
extends Area

var powerup_id: String = "rapid_bolts"
var owner_car: Node = null
var target_car: Node = null
var velocity: Vector3 = Vector3.ZERO
var lifetime: float = 4.5
var damage: float = 35.0

func _ready() -> void:
	connect("body_entered", self, "_on_body_entered")
	var cs: CollisionShape = CollisionShape.new()
	var sp: SphereShape = SphereShape.new()
	sp.radius = 1.1
	cs.shape = sp
	add_child(cs)

	var p: CPUParticles = CPUParticles.new()
	p.amount = int(max(8, Settings.get_particle_budget() / 2))
	p.lifetime = 0.25
	var m: CubeMesh = CubeMesh.new()
	m.size = Vector3(0.35, 0.35, 0.7)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.albedo_color = Color("#FF6A2A") if powerup_id == "homing_triple" else Color("#FFD24A")
	m.material = mat
	p.mesh = m
	add_child(p)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if target_car != null and is_instance_valid(target_car) and powerup_id in ["homing_triple", "leader_strike"]:
		var dir: Vector3 = (target_car.global_transform.origin - global_transform.origin).normalized()
		velocity = velocity.linear_interpolate(dir * velocity.length(), clamp(delta * 5.0, 0.0, 1.0))
	global_transform.origin += velocity * delta

func _on_body_entered(body: Node) -> void:
	if body != null and body.has_method("take_combat_hit") and body != owner_car:
		var victim: Node = body
		Events.emit_signal("powerup_hit", owner_car, victim, powerup_id)
		victim.take_combat_hit(owner_car, damage, powerup_id)
		queue_free()
