class_name ReplayRecorder
extends Node

const MAX_FRAMES: int = 3600

var frames: Array = []
var write_index: int = 0
var is_recording: bool = true

func record_snapshot(racers: Array, time_s: float) -> void:
	if not is_recording:
		return
	var snap: Dictionary = {"t": time_s, "cars": []}
	for r in racers:
		if is_instance_valid(r):
			snap["cars"].append({"t": r.global_transform, "s": r.speed_kmh})
	if frames.size() < MAX_FRAMES:
		frames.append(snap)
	else:
		frames[write_index] = snap
	write_index = (write_index + 1) % MAX_FRAMES

func get_frame_count() -> int:
	return frames.size()

func get_frame_at_ratio(ratio: float) -> Dictionary:
	if frames.empty():
		return {}
	var idx: int = int(clamp(round(ratio * float(frames.size() - 1)), 0, frames.size() - 1))
	return frames[idx]
