class_name LapTracker
extends Node

# Laps are counted on the checkpoint sequence, not on raw curve offsets.
# Curve offsets are unreliable near a closed loop's seam: get_closest_offset()
# can return an end-of-curve value for a car sitting at the start line, which made
# every race report lap 2 a few frames after the countdown.

var total_laps: int = 3
var _next_checkpoint: Dictionary = {}
const CHECKPOINT_RADIUS: float = 26.0

func update_racer(racer: ArcadeVehicle, checkpoints: Array) -> bool:
	var n: int = checkpoints.size()
	if n == 0:
		return false
	if not _next_checkpoint.has(racer):
		# The grid sits just past checkpoint 0, so the next one to collect is 1.
		_next_checkpoint[racer] = 1
	var idx: int = int(_next_checkpoint[racer])
	var cp: Dictionary = checkpoints[idx]
	var pos: Vector3 = cp["position"]
	if racer.global_transform.origin.distance_to(pos) <= CHECKPOINT_RADIUS:
		_next_checkpoint[racer] = (idx + 1) % n
		if idx == 0:
			racer.current_lap += 1
			Events.emit_signal("lap_completed", racer, racer.current_lap)
			if racer.current_lap > total_laps:
				return true
	racer.race_progress = float(racer.current_lap - 1) + float(idx) / float(n)
	return false

# Read-only view of which checkpoint a car is heading for. Gate Drift watches it to
# award a bonus when a gate is taken mid-slide.
func next_checkpoint_index(racer: ArcadeVehicle) -> int:
	if not _next_checkpoint.has(racer):
		return 1
	return int(_next_checkpoint[racer])
