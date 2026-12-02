class_name PowerUpPickup
extends Area

export(String) var powerup_id: String = "homing_triple"
var _respawn_timer: float = 0.0

func _ready() -> void:
	connect("body_entered", self, "_on_body_entered")
	var cs: CollisionShape = CollisionShape.new()
	var sp: SphereShape = SphereShape.new()
	sp.radius = 2.0
	cs.shape = sp
	add_child(cs)

	var mi: MeshInstance = MeshInstance.new()
	var cm: CubeMesh = CubeMesh.new()
	cm.size = Vector3(1.6, 1.6, 1.6)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.albedo_color = Color("#F2A33A")
	mat.metallic = 0.3
	mat.roughness = 0.45
	mat.emission_enabled = true
	mat.emission = Color("#F2A33A")
	mat.emission_energy = 0.35
	cm.material = mat
	mi.mesh = cm
	add_child(mi)

func _process(delta: float) -> void:
	rotate_y(delta * 2.2)
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			visible = true
			set_deferred("monitoring", true)

func _on_body_entered(body: Node) -> void:
	if not visible:
		return
	if body is ArcadeVehicle:
		var v: ArcadeVehicle = body as ArcadeVehicle
		if v.pickup_powerup(powerup_id):
			visible = false
			set_deferred("monitoring", false)
			_respawn_timer = 6.0
