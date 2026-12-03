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
var _did_warp: bool = false

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--event="): Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
		if a.begins_with("--warp="): _warp = float(a.substr(7))
		if a.begins_with("--takedowns="): _takedowns = int(a.substr(12))
		if a.begins_with("--drift="): _drift = a.substr(8) == "1"
		if a.begins_with("--quality="):
			var q: String = a.substr(10)
			if q == "low": Settings.quality_preset = Settings.PRESET_LOW
			elif q == "high": Settings.quality_preset = Settings.PRESET_HIGH
			else: Settings.quality_preset = Settings.PRESET_MEDIUM
	Settings.assist_mode = true
	Engine.time_scale = 1.0
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)
	Input.action_press("accelerate")
	print("[mode_shot] event ", Game.selected_event_path)

func _physics_process(_d: float) -> void:
	# Get up to speed first, then hold the handbrake and steer so Gate Drift scores from a real slide.
	var sliding: bool = _drift and _n > 42 and _n < _frames - 4
	if sliding:
		Input.action_press("handbrake")
		Input.action_press("steer_right")
	else:
		Input.action_release("handbrake")
		Input.action_release("steer_right")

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
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		if _race.player_car != null:
			print("[mode_shot] player speed ", int(round(_race.player_car.speed_kmh)), " km/h")
		print("[mode_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
