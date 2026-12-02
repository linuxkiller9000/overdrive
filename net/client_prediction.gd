class_name ClientPrediction
extends Reference

const INTERP_DELAY_S: float = 0.100

var snapshots: Array = [] # Array of {"t": float, "pos": Vector3, "rot_y": float, "vel": Vector3}

func push_snapshot(timestamp_s: float, pos: Vector3, rot_y: float, vel: Vector3) -> void:
	snapshots.append({"t": timestamp_s, "pos": pos, "rot_y": rot_y, "vel": vel})
	while snapshots.size() > 32:
		snapshots.pop_front()

func sample_interpolated(render_time_s: float) -> Dictionary:
	if snapshots.empty():
		return {}
	var target_t: float = render_time_s - INTERP_DELAY_S
	if snapshots.size() == 1 or target_t <= float(snapshots[0]["t"]):
		return snapshots[0]
	var last_idx: int = snapshots.size() - 1
	if target_t >= float(snapshots[last_idx]["t"]):
		var last: Dictionary = snapshots[last_idx]
		var dt: float = clamp(target_t - float(last["t"]), 0.0, 0.15)
		return {
			"t": target_t,
			"pos": last["pos"] + last["vel"] * dt,
			"rot_y": last["rot_y"],
			"vel": last["vel"]
		}
	for i in range(last_idx):
		var a: Dictionary = snapshots[i]
		var b: Dictionary = snapshots[i + 1]
		if target_t >= float(a["t"]) and target_t <= float(b["t"]):
			var span: float = max(0.0001, float(b["t"]) - float(a["t"]))
			var alpha: float = clamp((target_t - float(a["t"])) / span, 0.0, 1.0)
			return {
				"t": target_t,
				"pos": a["pos"].linear_interpolate(b["pos"], alpha),
				"rot_y": lerp_angle(float(a["rot_y"]), float(b["rot_y"]), alpha),
				"vel": a["vel"].linear_interpolate(b["vel"], alpha)
			}
	return snapshots[last_idx]
