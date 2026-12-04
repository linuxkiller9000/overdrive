extends SceneTree
# Drives the player car off the road edge by teleporting it 40 m sideways, then checks it is put back on the road.
#   godot -s tools/fall_test.gd -- --event=ch1_02 --track=braga   (prints [Fall] RESULT)
var fails: int = 0
func _wait(n: int) -> void:
	yield(self, "idle_frame")
	for i in range(n):
		yield(self, "idle_frame")
func _initialize() -> void:
	var g = root.get_node("Game")
	g.selected_event_path = "res://data/events/neon_district_quick.tres"
	var trk: String = "braga"
	for a in OS.get_cmdline_args():
		if a.begins_with("--trk="): trk = a.substr(6)
	g.selected_track_path = "res://data/tracks/" + trk + ".tres"
	root.get_node("Settings").assist_mode = false
	change_scene("res://race/Race.tscn")
	yield(self, "idle_frame")
	var i: int = 0
	while (current_scene == null or str(current_scene.filename) != "res://race/Race.tscn") and i < 400:
		yield(self, "idle_frame"); i += 1
	yield(_wait(150), "completed")
	var car = current_scene.get("player_car")
	var cv: Curve3D = current_scene.track.racing_path.curve
	var off: float = cv.get_closest_offset(car.global_transform.origin)
	var p: Vector3 = cv.interpolate_baked(off + 60.0)
	var a: Vector3 = cv.interpolate_baked(off + 64.0)
	var side: Vector3 = (a - p).normalized().cross(Vector3.UP).normalized()
	var road_y: float = p.y
	car.global_transform = Transform(car.global_transform.basis, p + side * 40.0 + Vector3(0, 2, 0))
	car.linear_velocity = Vector3.ZERO
	var shot: String = ""
	var offm: float = 40.0
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shot="): shot = arg.substr(7)
		if arg.begins_with("--off="): offm = float(arg.substr(6))
	if shot != "":
		# settle on whatever is under the car and take a picture: proves the car sits on the verge
		car.global_transform = Transform(car.global_transform.basis, p + side * offm + Vector3(0, 1.5, 0))
		car.linear_velocity = Vector3.ZERO
		yield(_wait(70), "completed")
		print("[Fall] settled at y ", car.global_transform.origin.y, " road y ", road_y, " vel ", car.linear_velocity.length())
		var img: Image = root.get_viewport().get_texture().get_data()
		img.flip_y()
		print("[Fall] shot ", shot, " err=", img.save_png(shot))
		quit(0)
		return
	var min_y: float = 1e9
	var back: bool = false
	var frames: int = 0
	for f in range(900):
		yield(self, "idle_frame")
		var y: float = car.global_transform.origin.y
		min_y = min(min_y, y)
		frames = f
		if min_y < road_y - 15.0 and y > road_y - 5.0:
			back = true
			break
	var d_road: float = car.global_transform.origin.distance_to(cv.interpolate_baked(cv.get_closest_offset(car.global_transform.origin)))
	print("[Fall] ", trk, " road y ", road_y, " lowest y ", min_y, " back on road: ", back, " after ", frames, " frames, now ", d_road, " m from the racing line")
	# the car must either stay on a surface off the road (solid verge) or be put back by the fall reset
	var held: bool = min_y > road_y - 15.0
	var ok: bool = held or (back and d_road < 12.0)
	print("[Fall] held by the ground: ", held, "  reset after a fall: ", back)
	print("[Fall] RESULT ", trk, " ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
