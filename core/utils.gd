class_name Utils
extends Reference

static func basis_looking_at(dir: Vector3, up: Vector3 = Vector3.UP) -> Basis:
	return Transform(Basis(), Vector3.ZERO).looking_at(dir, up).basis

static func kmh_to_mps(kmh: float) -> float:
	return kmh / 3.6

static func mps_to_kmh(mps: float) -> float:
	return mps * 3.6
