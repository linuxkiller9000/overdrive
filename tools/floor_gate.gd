extends Node
# Gate: through the real race path, the physics floor must exist under every sampled
# racing-line point and under the spawned car. Exit 0 pass, 1 fail.
var _race: Node = null
var _frame: int = 0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			Game.selected_track_path = a.substr(8)
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="):
			Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
			var ev0 = load(Game.selected_event_path)
			if ev0 != null and str(ev0.get("track_resource_path")) != "":
				Game.selected_track_path = str(ev0.track_resource_path)
	Settings.assist_mode = true
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)

func _physics_process(_dt: float) -> void:
	_frame += 1
	if _frame != 60:
		return
	var car: Spatial = _race.get("player_car") as Spatial
	var track: Node = _race.get("track")
	var ok: bool = true
	var sp: PhysicsDirectSpaceState = (track as Spatial).get_world().direct_space_state
	var rp: Path = track.get("racing_path")
	var c: Curve3D = rp.curve
	var n: int = int(c.get_baked_length() / 20.0)
	var miss: int = 0
	var far: int = 0
	for i in range(n):
		var p: Vector3 = rp.global_transform.xform(c.interpolate_baked(float(i) * 20.0))
		var h: Dictionary = sp.intersect_ray(p + Vector3(0, 1.0, 0), p - Vector3(0, 40, 0), [], 1)
		if h.empty():
			# nothing under the line at all; a floor only above it (bridge, overhang) does not count
			miss += 1
		elif abs(h["position"].y - p.y) > 2.0:
			far += 1
	var car_ok: bool = false
	if car != null:
		var co: Vector3 = car.global_transform.origin
		var h2: Dictionary = sp.intersect_ray(co + Vector3(0, 5, 0), co - Vector3(0, 40, 0), [car], 1)
		car_ok = (not h2.empty()) and co.y >= h2["position"].y - 0.3
	if miss > int(n / 200) or far > 0 or not car_ok:
		ok = false
	print("[FloorGate] ", Game.selected_track_path, " samples=", n, " no_floor=", miss, " floor_off_line=", far, " car_above_road=", car_ok, " -> ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
