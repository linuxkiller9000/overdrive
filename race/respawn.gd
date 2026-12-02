class_name RespawnHelper
extends Reference

static func is_wrong_way(vehicle: ArcadeVehicle, curve: Curve3D) -> bool:
	if vehicle == null or curve == null or vehicle.speed_kmh < 25.0:
		return false
	var off: float = curve.get_closest_offset(vehicle.global_transform.origin)
	var p0: Vector3 = curve.interpolate_baked(off)
	var p1: Vector3 = curve.interpolate_baked(fmod(off + 4.0, curve.get_baked_length()))
	var track_fwd: Vector3 = (p1 - p0).normalized()
	var car_fwd: Vector3 = -vehicle.global_transform.basis.z
	return car_fwd.dot(track_fwd) < -0.35
