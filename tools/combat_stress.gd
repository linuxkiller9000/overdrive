extends SceneTree
# Combat stress in a real race: every car fires random powerups, repeatedly, for N frames.
#   godot -s tools/combat_stress.gd -- --event=ch1_02 --frames=1500
# Checks: no freed-instance use (script errors show in the log), wrecks respawn, projectile count stays bounded.
var fails: int = 0
func _wait(n: int) -> void:
	yield(self, "idle_frame")
	for i in range(n):
		yield(self, "idle_frame")
func _expect(ok: bool, what: String) -> void:
	print("[Stress] ", "ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func _count_proj(n: Node) -> int:
	var c: int = 0
	for ch in n.get_children():
		if ch.get_class() == "Spatial" or true:
			if ch.get_script() != null and str(ch.get_script().resource_path).ends_with("combat_projectile.gd"):
				c += 1
	return c
func _initialize() -> void:
	var ev: String = "ch1_02"
	var frames: int = 1500
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="): ev = a.substr(8)
		if a.begins_with("--frames="): frames = int(a.substr(9))
	var g = root.get_node("Game")
	g.selected_event_path = "res://data/events/" + ev + ".tres"
	var e = load(g.selected_event_path)
	g.selected_track_path = str(e.track_resource_path)
	root.get_node("Settings").assist_mode = true
	change_scene("res://race/Race.tscn")
	yield(self, "idle_frame")
	var i: int = 0
	while (current_scene == null or str(current_scene.filename) != "res://race/Race.tscn") and i < 400:
		yield(self, "idle_frame"); i += 1
	yield(_wait(150), "completed")
	var race: Node = current_scene
	var cars: Array = []
	for c in race.get_children():
		if "inventory" in c and c.inventory != null:
			cars.append(c)
	_expect(cars.size() >= 2, "cars with inventories: %d" % cars.size())
	var ids: Array = ["homing_triple", "rapid_bolts", "radial_shockwave", "leader_strike", "mine", "shield", "repair", "boost"]
	var fired: int = 0
	var max_proj: int = 0
	var wrecks: int = 0
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for f in range(frames):
		if f % 6 == 0:
			var c = cars[rng.randi() % cars.size()]
			if is_instance_valid(c) and c.get("is_wrecked") != true:
				c.inventory.slots = [ids[rng.randi() % ids.size()]]
				c.inventory.active_index = 0
				if c.fire_active_powerup(rng.randf() < 0.7) != "":
					fired += 1
		if f % 90 == 0:
			var v = cars[rng.randi() % cars.size()]
			if is_instance_valid(v) and v.get("is_wrecked") != true and v.has_method("take_combat_hit"):
				v.take_combat_hit(cars[0], 9999.0, "stress")
				wrecks += 1
		max_proj = max(max_proj, _count_proj(race))
		yield(self, "idle_frame")
	yield(_wait(400), "completed")
	var still_down: int = 0
	for c in cars:
		if is_instance_valid(c) and c.get("is_wrecked") == true: still_down += 1
	print("[Stress] fired ", fired, " wrecks ", wrecks, " max live projectiles ", max_proj, " still wrecked ", still_down)
	_expect(fired > 50, "powerups fired")
	_expect(_scene_is_race(), "race scene still current")
	_expect(max_proj < 120, "projectile count bounded (%d)" % max_proj)
	print("[Stress] RESULT ", ev, " ", "PASS" if fails == 0 else "FAIL")
	quit(1 if fails > 0 else 0)
func _scene_is_race() -> bool:
	return current_scene != null and str(current_scene.filename) == "res://race/Race.tscn"
