extends Node
# Dev capture: runs the real race path (countdown, bot start), then walks the
# player car through the track's checkpoint sequence one checkpoint per frame so
# the lap completes and the race manager shows its held FINISH banner. The banner,
# HUD and results path are the real ones; only the lap is shortened. Never shipped
# (tools/ is excluded from exports).
var _race: Node = null
var _state: int = 0   # 0 waiting for RACING, 10 teleporting, 1 banner up, 2 done
var _hold: int = 0
var _frames: int = 0
var _tp_i: int = 0
var _tp_seq: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="):
			Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
	if ResourceLoader.exists(Game.selected_event_path):
		var ev0 = load(Game.selected_event_path)
		if ev0 != null and str(ev0.get("track_resource_path")) != "":
			Game.selected_track_path = str(ev0.track_resource_path)
	Game.quick_laps = 1
	Game.quick_ai = 1
	Settings.assist_mode = true
	Engine.time_scale = 6.0
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	# The mirror viewport doubles llvmpipe's per-frame cost; the banner shot doesn't need it.
	var h: Node = _race.get_node_or_null("RaceHUD")
	if h != null:
		h.set("show_mirror", false)
	add_child(_race)
	print("[finish_shot] racing ", Game.selected_track_path)

func _process(_dt: float) -> void:
	# While the banner is up, pin the camera behind the car: the teleports left
	# the chase cam's smoothing chasing ghosts, and it can end up inside a wall.
	if _state == 1 and _race != null:
		var car: Spatial = _race.get("player_car")
		var cam: Camera = get_viewport().get_camera()
		if car != null and cam != null:
			var fwd: Vector3 = -car.global_transform.basis.z.normalized()
			var eye: Vector3 = car.global_transform.origin - fwd * 8.5 + Vector3(0, 3.2, 0)
			cam.global_transform = Transform(Basis(), eye).looking_at(car.global_transform.origin + Vector3(0, 1.2, 0), Vector3.UP)

func _physics_process(_dt: float) -> void:
	if _race == null:
		return
	_frames += 1
	if _frames % 120 == 0:
		var f: File = File.new()
		if f.open("/tmp/finish_shot_progress.txt", File.WRITE) == OK:
			f.store_string("frame %d phase %d state %d\n" % [_frames, int(_race.get("phase")), _state])
			f.close()
	var phase: int = int(_race.get("phase"))
	if _state == 0:
		if phase == 2:   # Phase.RACING
			var track: Node = _race.get("track")
			var cps: Array = track.get("checkpoints") if track != null else []
			for i in range(1, cps.size()):
				_tp_seq.append(cps[i]["position"])
			if cps.size() > 0:
				_tp_seq.append(cps[0]["position"])   # the line, last
			_state = 10
	elif _state == 10:
		if phase == 3:   # Phase.FINISHED
			_state = 1
			_hold = 8   # capture fast: stunt popups (airtime) can overwrite the banner
			# No more stunt popups once the banner is up; it must hold until results.
			var hud2: Node = _race.get_node_or_null("RaceHUD")
			if hud2 != null:
				if Events.is_connected("stunt", hud2, "_on_stunt"):
					Events.disconnect("stunt", hud2, "_on_stunt")
			print("[finish_shot] FINISH banner up, capturing")
		elif _tp_i < _tp_seq.size():
			var car: Spatial = _race.get("player_car")
			if car != null:
				car.set("linear_velocity", Vector3.ZERO)
				car.set("angular_velocity", Vector3.ZERO)
				var t: Transform = car.global_transform
				t.origin = _tp_seq[_tp_i] + Vector3(0, 0.3, 0)
				car.global_transform = t
			_tp_i += 1
	elif _state == 1:
		_hold -= 1
		if _hold <= 0:
			var img: Image = get_viewport().get_texture().get_data()
			img.flip_y()
			img.save_png("/downloads/ui_finish.png")
			print("[finish_shot] saved /downloads/ui_finish.png")
			_state = 2
			get_tree().quit()
