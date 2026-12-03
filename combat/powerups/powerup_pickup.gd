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

	var Icons = load("res://ui/hud/powerup_icons.gd")
	var col: Color = Icons.color_of(powerup_id)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.albedo_color = col
	mat.metallic = 0.2
	mat.roughness = 0.4
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy = 0.8
	_body = Spatial.new()
	_body.translation = Vector3(0, 1.0, 0)
	add_child(_body)
	var parts: Array = _parts(powerup_id)
	for pt in parts:
		var mi: MeshInstance = MeshInstance.new()
		mi.mesh = pt[0]
		mi.material_override = mat
		mi.transform = pt[1]
		_body.add_child(mi)
	# flat ground ring in the same colour so each type reads from far away
	var ring: MeshInstance = MeshInstance.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 1.8
	ring.mesh = tm
	ring.material_override = mat
	ring.translation = Vector3(0, 0.15, 0)
	add_child(ring)

func _parts(id: String) -> Array:
	var out: Array = []
	match id:
		"homing_triple":
			for k in range(3):
				var m: CylinderMesh = CylinderMesh.new()
				m.top_radius = 0.0
				m.bottom_radius = 0.28
				m.height = 1.1
				out.append([m, Transform(Basis(Vector3(0, 0, 1), (k - 1) * 0.5), Vector3((k - 1) * 0.55, 0, 0))])
		"rapid_bolts":
			for k in range(3):
				var m2: PrismMesh = PrismMesh.new()
				m2.size = Vector3(0.45, 1.1, 0.25)
				out.append([m2, Transform(Basis(Vector3(0, 0, 1), 0.0), Vector3((k - 1) * 0.6, (k % 2) * 0.3, 0))])
		"radial_shockwave":
			var t: TorusMesh = TorusMesh.new()
			t.inner_radius = 0.45
			t.outer_radius = 0.85
			out.append([t, Transform(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)])
			var s0: SphereMesh = SphereMesh.new()
			s0.radius = 0.25
			s0.height = 0.5
			out.append([s0, Transform.IDENTITY])
		"leader_strike":
			var cb: CubeMesh = CubeMesh.new()
			cb.size = Vector3(0.9, 0.9, 0.9)
			out.append([cb, Transform(Basis(Vector3(0, 0, 1), PI * 0.25), Vector3.ZERO)])
			var sp: PrismMesh = PrismMesh.new()
			sp.size = Vector3(0.6, 0.7, 0.3)
			out.append([sp, Transform(Basis(), Vector3(0, 0.95, 0))])
		"mine":
			var sm: SphereMesh = SphereMesh.new()
			sm.radius = 0.6
			sm.height = 1.2
			out.append([sm, Transform.IDENTITY])
			for k in range(6):
				var sk: CylinderMesh = CylinderMesh.new()
				sk.top_radius = 0.0
				sk.bottom_radius = 0.14
				sk.height = 0.5
				var dir: Vector3 = Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0))
				out.append([sk, Transform(Basis(Vector3(0, 0, 1), -PI * 0.5).rotated(Vector3.UP, -k * PI / 3.0), dir * 0.75)])
		"shield":
			var sh: CylinderMesh = CylinderMesh.new()
			sh.top_radius = 0.85
			sh.bottom_radius = 0.55
			sh.height = 0.3
			out.append([sh, Transform(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)])
		"repair":
			var a: CubeMesh = CubeMesh.new()
			a.size = Vector3(1.3, 0.42, 0.42)
			var b: CubeMesh = CubeMesh.new()
			b.size = Vector3(0.42, 1.3, 0.42)
			out.append([a, Transform.IDENTITY])
			out.append([b, Transform.IDENTITY])
		"boost":
			for k in range(2):
				var ar: PrismMesh = PrismMesh.new()
				ar.size = Vector3(1.1, 0.7, 0.3)
				out.append([ar, Transform(Basis(), Vector3(0, -0.4 + k * 0.6, 0))])
		_:
			var cb2: CubeMesh = CubeMesh.new()
			cb2.size = Vector3(1.2, 1.2, 1.2)
			out.append([cb2, Transform.IDENTITY])
	return out

var _body: Spatial = null
var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	if _body != null:
		_body.rotate_y(delta * 2.2)
		_body.translation.y = 1.0 + 0.15 * sin(_t * 2.5)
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
			if v.get("v_audio") != null:
				# Each power-up reads differently on pickup instead of one generic blip.
				v.v_audio.play_oneshot("res://audio/sfx/pu_pickup.wav", _pickup_pitch(powerup_id))
			visible = false
			set_deferred("monitoring", false)
			_respawn_timer = 6.0

func _pickup_pitch(id: String) -> float:
	match id:
		"boost":
			return 0.92
		"shield":
			return 1.26
		"repair":
			return 1.12
		"radial_shockwave":
			return 0.84
		"homing_triple":
			return 1.06
		"leader_strike":
			return 1.34
		"rapid_bolts":
			return 1.18
		"mine":
			return 0.88
	return 1.0
