extends SceneTree
# Flow test through the real scene changes: race -> pause -> restart (x2, double tap) -> pause -> quit.
#   godot -s tools/flow_test.gd -- --event=ch1_01
# Prints [Flow] lines; exit 1 if any step fails.
var fails: int = 0

func _wait(n: int) -> void:
	yield(self, "idle_frame")
	for i in range(n):
		yield(self, "idle_frame")

func _find_pause(n: Node) -> Node:
	if n.get_script() != null and str(n.get_script().resource_path).ends_with("pause_menu.gd"):
		return n
	for c in n.get_children():
		var r: Node = _find_pause(c)
		if r != null:
			return r
	return null

func _expect(ok: bool, what: String) -> void:
	print("[Flow] ", "ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1

func _scene_is(path: String) -> bool:
	return current_scene != null and str(current_scene.filename) == path

func _wait_scene(path: String, max_frames: int) -> void:
	var i: int = 0
	yield(self, "idle_frame")
	while not _scene_is(path) and i < max_frames:
		yield(self, "idle_frame")
		i += 1

func _initialize() -> void:
	var ev: String = "ch1_01"
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="):
			ev = a.substr(8)
	var g = root.get_node("Game")
	g.quick_laps = 0
	g.selected_event_path = "res://data/events/" + ev + ".tres"
	var e = load(g.selected_event_path)
	if e != null and str(e.get("track_resource_path")) != "":
		g.selected_track_path = str(e.track_resource_path)
	for a in OS.get_cmdline_args():
		if a.begins_with("--trk="):
			g.selected_track_path = "res://data/tracks/" + a.substr(6) + ".tres"
	var sl = root.get_node("SceneLoader")
	root.get_node("Settings").assist_mode = not ("--noassist" in OS.get_cmdline_args())
	print("[Flow] event ", ev, " mode ", e.mode if e != null else "?", " track ", g.selected_track_path)
	if "--loading" in OS.get_cmdline_args():
		sl.change_scene("res://race/Race.tscn", true)
	else:
		change_scene("res://race/Race.tscn")
	yield(_wait_scene("res://race/Race.tscn", 300), "completed")
	if "--early" in OS.get_cmdline_args():
		for k in range(8):
			var c0 = current_scene.get("player_car")
			if c0 != null:
				print("[Early] k", k, " y ", c0.global_transform.origin.y, " vel ", c0.linear_velocity, " ctrl ", c0.get("controls_enabled"))
			yield(_wait(8), "completed")
	yield(_wait(120), "completed")
	_expect(_scene_is("res://race/Race.tscn"), "race scene up")
	var car = current_scene.get("player_car")
	_expect(car != null and is_instance_valid(car), "player car exists")
	if car != null and is_instance_valid(car):
		var y0: float = car.global_transform.origin.y
		for k in range(4):
			yield(_wait(60), "completed")
			print("[Flow] t", k, " car at ", car.global_transform.origin, " vel ", car.linear_velocity)
		var y1: float = car.global_transform.origin.y
		print("[Flow] car at ", car.global_transform.origin, " y ", y0, " -> ", y1, " after 240 frames, speed ", car.linear_velocity.length())
		_expect(y1 > y0 - 15.0, "car is not falling through the track")
	var pm: Node = _find_pause(current_scene)
	_expect(pm != null, "pause menu found")
	if pm == null:
		quit(1)
		return
	pm._open_menu()
	yield(_wait(10), "completed")
	_expect(paused, "tree paused with menu open")
	# restart, tapped twice
	pm._on_restart()
	pm._on_restart()
	yield(_wait(30), "completed")
	yield(_wait_scene("res://race/Race.tscn", 900), "completed")
	yield(_wait(120), "completed")
	_expect(_scene_is("res://race/Race.tscn"), "back in a race after restart (double tap)")
	_expect(not paused, "tree not paused after restart")
	var car2 = current_scene.get("player_car") if current_scene != null else null
	_expect(car2 != null and is_instance_valid(car2), "player car exists after restart")
	_expect(root.get_children().size() < 40, "no node pile-up in root (%d)" % root.get_children().size())
	# pause, then quit to the menu
	var pm2: Node = _find_pause(current_scene)
	_expect(pm2 != null, "pause menu found after restart")
	if pm2 != null:
		pm2._open_menu()
		yield(_wait(5), "completed")
		pm2._on_quit()
		yield(_wait_scene("res://ui/screens/MainMenu.tscn", 600), "completed")
		yield(_wait(20), "completed")
		_expect(_scene_is("res://ui/screens/MainMenu.tscn"), "main menu after quit")
		_expect(not paused, "tree not paused at menu")
	print("[Flow] RESULT ", ev, " ", "PASS" if fails == 0 else "FAIL")
	quit(0 if fails == 0 else 1)
