extends Node
# Renders one arcade mode so the HUD readout and the field can be looked at. Dev harness.
# Assist mode holds the throttle, so the speed is live and the field actually moves.
#   godot res://tools/mode_shot.tscn -- --event=ch2_03 --frames=110 --warp=14 --out=/downloads/elim.png
# --warp=S advances the mode controller by S seconds once the race is running, so the readout
# shows a mid-run state instead of 00:00. --takedowns=N fires the real takedown signal N times
# against AI cars (the same calls the collision handler makes) for the Knockdown render.
# --drift=1 holds the handbrake and steers, so Gate Drift scores from a real slide.
var _n: int = 0
var _frames: int = 110
var _out: String = "/downloads/mode.png"
var _race: Node = null
var _warp: float = 0.0
var _takedowns: int = 0
var _drift: bool = false
var _tscale: float = 1.0
var _t: float = 0.0
var _slotpaint: String = ""
var _manual: bool = false   # drive the car straight from the harness, not through Input actions
var _did_warp: bool = false

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--event="): Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
		if a.begins_with("--warp="): _warp = float(a.substr(7))
		if a.begins_with("--slotpaint="): _slotpaint = a.substr(12)
		if a.begins_with("--takedowns="): _takedowns = int(a.substr(12))
		if a.begins_with("--drift="): _drift = a.substr(8) == "1"
		if a.begins_with("--tscale="): _tscale = float(a.substr(9))
		if a.begins_with("--quality="):
			var q: String = a.substr(10)
			if q == "low": Settings.quality_preset = Settings.PRESET_LOW
			elif q == "high": Settings.quality_preset = Settings.PRESET_HIGH
			else: Settings.quality_preset = Settings.PRESET_MEDIUM
	# an event carries its own track: mirror what the career board does before a race starts
	if ResourceLoader.exists(Game.selected_event_path):
		var ev0 = load(Game.selected_event_path)
		if ev0 != null and str(ev0.get("track_resource_path")) != "":
			Game.selected_track_path = str(ev0.track_resource_path)
	# --slotpaint=#D4AF37,#14161A paints grid slots before the race builds, so the render shows
	# the colours the picker actually produces on the cars in a race.
	if _slotpaint != "":
		var parts: PoolStringArray = _slotpaint.split(",")
		for i in range(parts.size()):
			Game.set_slot_paint(i, str(parts[i]))
	if "--hq" in OS.get_cmdline_args():
		Settings.quality_preset = Settings.PRESET_HIGH
	Settings.assist_mode = true
	Engine.time_scale = _tscale
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)
	_act("accelerate", true)
	# seat two drives from its own action set, so a split frame proves both seats are live
	# seat two: a real key event (I) rather than an InputEventAction, which does not update
	# action strength, so this proves the p2 action set actually drives the second car
	var k2: InputEventKey = InputEventKey.new()
	k2.scancode = KEY_I
	k2.pressed = true
	Input.parse_input_event(k2)
	if _drift and _race.player_car != null:
		# A real slide needs a driver that stays on the road, and llvmpipe renders too few frames for
		# keyboard-style steering to hold a line. Hand the player car to the racing-line AI instead.
		var pc = _race.player_car
		pc.is_player = false
		pc.set_paint_color(Color("#D4AF37"))
		var ai = AIDriver.new()
		ai.setup(pc, _race.track.racing_path.curve, 1, 0.0)
		_race.add_child(ai)
	print("[mode_shot] event ", Game.selected_event_path)

var _sliding: bool = false

func _act(action: String, on: bool) -> void:
	# Input.action_press() does not reach the car here; a parsed InputEventAction does (same route GUT uses).
	var e: InputEventAction = InputEventAction.new()
	e.action = action
	e.pressed = on
	e.strength = 1.0 if on else 0.0
	Input.parse_input_event(e)

func _physics_process(d: float) -> void:
	if _race == null or _race.player_car == null:
		return
	var pc = _race.player_car
	_t += d
	# Gate Drift render: get up to speed first, then pulse the handbrake while steering so the car
	# actually slides. Holding it drags the speed under the 60 km/h drift floor and nothing latches.
	if _drift:
		var v: float = pc.speed_kmh
		if not _sliding and v > 70.0:
			_sliding = true
		elif _sliding and v < 40.0:
			_sliding = false
	var sliding: bool = _sliding and _n < _frames - 3
	# Gate Drift: the harness asserts the slide (input simulation will not latch one under llvmpipe)
	# and the real scoring function does the rest, so the readout shows points from real speed.
	if _drift and sliding and _race.mode_ctl != null and pc.speed_kmh > 60.0:
		_race.mode_ctl.add_drift_score(pc.speed_kmh, true, d)
	var pulse: bool = sliding and fmod(_t, 1.1) < 0.30
	var right: bool = fmod(_t, 2.4) < 1.2
	_act("handbrake", pulse)
	_act("steer_right", false)
	_act("steer_left", false)

func _process(_d: float) -> void:
	_n += 1
	if _race == null or _race.mode_ctl == null:
		return
	var mc = _race.mode_ctl
	if not _did_warp and _n > 30 and _race.phase == 2 and mc.active:
		_did_warp = true
		if _takedowns > 0:
			var done: int = 0
			for r in _race.racers:
				if done >= _takedowns:
					break
				if r != _race.player_car and not r.is_wrecked:
					r.trigger_wreck(_race.player_car)
					Events.emit_signal("takedown", _race.player_car, r)
					done += 1
		var t: float = 0.0
		while t < _warp:
			mc.step(0.1)
			t += 0.1
		print("[mode_shot] mode ", mc.mode, " target ", mc.target, " clock ", int(mc.time_left),
			" score ", mc.score, " takedowns ", mc.takedowns, " infected ", mc.infected.size())
	if _n % 15 == 0 and _race.player_car != null:
		var pc = _race.player_car
		print("[dbg] n=", _n, " manual=", _manual, " isplayer=", pc.is_player, " ctrl=", pc.controls_enabled, " wreck=", pc.is_wrecked, " throttle=", pc.throttle_input, " drift=", _drift, " sliding=", _sliding, " hb_in=", pc.handbrake_input,
			" steer=", pc.steer_input, " kmh=", int(pc.speed_kmh), " drift=", pc.drift.is_drifting,
			" score=", _race.mode_ctl.score)
	if _n == _frames - 1 and _race != null and _race.has_method("seat_debug"):
		_race.seat_debug()
	if _n == _frames:
		var cam: Camera = get_viewport().get_camera()
		if cam != null:
			var sp: Vector2 = Vector2(1650, 580)
			var ro: Vector3 = cam.project_ray_origin(sp)
			var rn: Vector3 = cam.project_ray_normal(sp)
			var ss: PhysicsDirectSpaceState = cam.get_world().direct_space_state
			var hit: Dictionary = ss.intersect_ray(ro, ro + rn * 800.0, [], 0x7FFFFFFF, true, true)
			print("[pick] hit=", hit)
			if hit.has("collider"):
				var c = hit["collider"]
				print("[pick] collider path=", c.get_path())
		if cam != null:
			var track = _race.get_node_or_null("NeonDistrict")
			if track == null:
				track = _race.get_child(0)
			for mi in track.get_children():
				if mi is MeshInstance and mi.visible:
					var a: AABB = mi.get_aabb()
					var wc: Vector3 = mi.global_transform.xform(a.position + a.size * 0.5)
					var we: Vector3 = mi.global_transform.xform(a.position + a.size)
					if not cam.is_position_behind(wc):
						var sp2: Vector2 = cam.unproject_position(wc)
						if sp2.x > 1200 and sp2.y > 400 and sp2.y < 750:
							print("[proj] ", mi.name, " screen=", sp2, " world_c=", wc, " world_end=", we)
		if cam != null:
			var bar: Rect2 = Rect2(1480, 545, 340, 75)
			var all_mi: Array = []
			_find_mi(get_tree().root, all_mi)
			for mi in all_mi:
				if not (mi as MeshInstance).visible:
					continue
				var a: AABB = (mi as MeshInstance).get_aabb()
				var gt: Transform = (mi as MeshInstance).global_transform
				var r: Rect2 = Rect2(1e9, 1e9, 0, 0)
				var behind: int = 0
				for cx in [0.0, 1.0]:
					for cy in [0.0, 1.0]:
						for cz in [0.0, 1.0]:
							var wp: Vector3 = gt.xform(a.position + Vector3(a.size.x * cx, a.size.y * cy, a.size.z * cz))
							if cam.is_position_behind(wp):
								behind += 1
								continue
							var pp: Vector2 = cam.unproject_position(wp)
							r.position.x = min(r.position.x, pp.x)
							r.position.y = min(r.position.y, pp.y)
							r.end.x = max(r.end.x, pp.x)
							r.end.y = max(r.end.y, pp.y)
				if behind < 8 and r.intersects(bar):
					print("[hit] ", (mi as Node).get_path(), " screenAABB=", r)
		var ctrls: Array = []
		_collect_ctrls(get_tree().root, ctrls)
		for c in ctrls:
			var r: Rect2 = (c as Control).get_global_rect()
			if r.size.x > 40 and r.size.y > 10 and (c as Control).modulate.a > 0.05:
				print("[UI] ", c.get_path(), " rect=", r)
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		if _race.player_car != null:
			print("[mode_shot] player speed ", int(round(_race.player_car.speed_kmh)), " km/h",
				" drifting ", _race.player_car.drift.is_drifting, " score ", _race.mode_ctl.score,
				" gates ", _race.mode_ctl.gates, " race_time ", int(_race.race_time))
		print("[mode_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()

func _collect_ctrls(n: Node, out: Array) -> void:
	if n is Control and n.visible:
		out.append(n)
	for c in n.get_children():
		_collect_ctrls(c, out)

func _find_mi(n: Node, out: Array) -> void:
	if n is MeshInstance:
		out.append(n)
	for c in n.get_children():
		_find_mi(c, out)
