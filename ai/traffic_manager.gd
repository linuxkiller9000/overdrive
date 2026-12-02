class_name TrafficManager
extends Spatial

export(int) var traffic_count: int = 12
export(float) var cruise_speed_mps: float = 22.0

var curve: Curve3D = null
var cars: Array = []

func spawn_traffic(track_curve: Curve3D) -> void:
	curve = track_curve
	if curve == null or curve.get_baked_length() <= 10.0:
		return
	var total_len: float = curve.get_baked_length()
	for i in range(traffic_count):
		var mi: MeshInstance = MeshInstance.new()
		var cm: CubeMesh = CubeMesh.new()
		cm.size = Vector3(1.8, 1.3, 4.2)
		var mat: SpatialMaterial = SpatialMaterial.new()
		mat.albedo_color = Color("#415A77") if i % 2 == 0 else Color("#778DA9")
		cm.material = mat
		mi.mesh = cm
		add_child(mi)
		cars.append({
			"node": mi,
			"offset": (total_len / float(traffic_count)) * float(i),
			"lane": -4.5 if i % 2 == 0 else 4.5,
			"near_miss_cd": 0.0
		})

func step_traffic(delta: float, player: ArcadeVehicle) -> int:
	if curve == null or cars.empty():
		return 0
	var total_len: float = curve.get_baked_length()
	var near_misses: int = 0
	for c in cars:
		c["offset"] = fmod(float(c["offset"]) + cruise_speed_mps * delta, total_len)
		var p: Vector3 = curve.interpolate_baked(float(c["offset"]))
		var ahead: Vector3 = curve.interpolate_baked(fmod(float(c["offset"]) + 4.0, total_len))
		var b: Basis = Utils.basis_looking_at((ahead - p).normalized())
		var pos: Vector3 = p + b.x * float(c["lane"]) + Vector3(0.0, 0.7, 0.0)
		c["node"].global_transform = Transform(b, pos)
		c["near_miss_cd"] = max(0.0, float(c["near_miss_cd"]) - delta)
		if player != null and c["near_miss_cd"] <= 0.0 and player.speed_kmh >= 140.0:
			var d: float = player.global_transform.origin.distance_to(pos)
			if d > 2.2 and d < 4.8:
				c["near_miss_cd"] = 2.5
				near_misses += 1
				player.nitro.add_nitro(14.0)
				Events.emit_signal("stunt", player, "NEAR MISS", 1)
	return near_misses
