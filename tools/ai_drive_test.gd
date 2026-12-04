extends SceneTree
# AI cars drive the racing line for N frames; prints how far each got along the line (catches a kerb or verge collision that stops or flips cars).
#   godot --fixed-fps 60 -s tools/ai_drive_test.gd -- --trk=braga --frames=1500
# ALWAYS pass --fixed-fps 60: without it physics follows wall-clock time and results swing with CPU load.
func _initialize() -> void:
	var trk: String = "braga"
	var frames: int = 1500
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--trk="): trk = arg.substr(6)
		if arg.begins_with("--frames="): frames = int(arg.substr(9))
	var g = root.get_node("Game")
	g.selected_event_path = "res://data/events/ch1_01.tres"
	g.selected_track_path = "res://data/tracks/" + trk + ".tres"
	g.quick_laps = 0
	change_scene("res://race/Race.tscn")
	yield(self, "idle_frame")
	var i: int = 0
	while (current_scene == null or str(current_scene.filename) != "res://race/Race.tscn") and i < 400:
		yield(self, "idle_frame"); i += 1
	var race = current_scene
	var cv: Curve3D = race.track.racing_path.curve
	var start: Dictionary = {}
	for f in range(frames):
		yield(self, "idle_frame")
		if f == 400:
			for c in race.racers:
				start[c] = cv.get_closest_offset(c.global_transform.origin)
	var L: float = cv.get_baked_length()
	var slow: int = 0
	var out: String = ""
	for c in race.racers:
		if c == race.player_car:
			continue
		var d: float = fposmod(cv.get_closest_offset(c.global_transform.origin) - float(start.get(c, 0.0)), L)
		var upright: bool = c.global_transform.basis.y.y > 0.5
		out += " %d%s" % [int(d), "" if upright else "(flipped)"]
		if d < 150.0 or not upright:
			slow += 1
	print("[AIDrive] ", trk, " AI progress in ", frames - 400, " frames (m):", out)
	print("[AIDrive] RESULT ", trk, " ", "PASS" if slow == 0 else "FAIL %d stuck or flipped" % slow)
	quit(0 if slow == 0 else 1)
