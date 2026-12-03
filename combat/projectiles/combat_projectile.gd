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
	# Soft additive glow trail in palette colours: orange for homing bolts,
	# gold for the rest, red for mines.
	var col: Color = Color("#D4AF37")
	if powerup_id == "homing_triple":
		col = Color("#E8761A")
	elif powerup_id == "mine":
		col = Color("#D42A1E")
	var p: CPUParticles = CPUParticles.new()
	p.amount = int(max(8, Settings.get_particle_budget() / 2))
	p.lifetime = 0.22
	p.direction = Vector3(0.0, 0.0, 1.0)
	p.spread = 12.0
	p.initial_velocity = 1.5
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(0, 0, 0, 1))
	p.color_ramp = ramp
	var m: QuadMesh = QuadMesh.new()
	m.size = Vector2(0.75, 0.75)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.albedo_color = col
	mat.albedo_texture = _glow_tex()
	m.material = mat
	p.mesh = m
	add_child(p)

static func _glow_tex() -> ImageTexture:
	var img: Image = Image.new()
	img.create(32, 32, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(32):
		for x in range(32):
			var d: float = Vector2(float(x) - 15.5, float(y) - 15.5).length() / 16.0
			var a: float = pow(clamp(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img)
	return tex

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
