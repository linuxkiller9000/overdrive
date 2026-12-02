class_name LapTracker
extends Node

var total_laps: int = 3
var _last_offsets: Dictionary = {}

func update_racer(racer: ArcadeVehicle, curve: Curve3D) -> bool:
	var length: float = max(1.0, curve.get_baked_length())
	var off: float = curve.get_closest_offset(racer.global_transform.origin)
	var prev: float = float(_last_offsets.get(racer, off))
	_last_offsets[racer] = off

	# Detect forward wrap across finish line
	if prev > length * 0.8 and off < length * 0.2:
		racer.current_lap += 1
		Events.emit_signal("lap_completed", racer, racer.current_lap)
		if racer.current_lap > total_laps:
			return true
	racer.race_progress = float(racer.current_lap - 1) + (off / length)
	return false
