class_name RacingLineHelper
extends Reference

static func get_lookahead_point(curve: Curve3D, world_pos: Vector3, lookahead_m: float) -> Vector3:
	if curve == null or curve.get_baked_length() <= 1.0:
		return world_pos
	var offset: float = curve.get_closest_offset(world_pos)
	var target_offset: float = fmod(offset + lookahead_m, curve.get_baked_length())
	return curve.interpolate_baked(target_offset)
