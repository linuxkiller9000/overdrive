extends Node
# Dev rig: a real race on a real track, driven through the touch input path into a
# long handbrake drift, photographed with the tyre smoke and skid marks on screen.
var _race: Node = null
var _frames: int = 0
var _phase: String = "wait"
var _t: float = 0.0
var _shots: int = 0

func _ready() -> void:
	Game.quick_laps = 1
	Game.quick_ai = 0
	Settings.assist_mode = true
	Settings.touch_auto_throttle = false
	Engine.time_scale = 3.0
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)

func _physics_process(dt: float) -> void:
	_frames += 1
	var car = _race.get("player_car")
	if _frames % 120 == 0:
		print("[rig] frame %d phase=%s car=%s speed=%s" % [_frames, str(_race.get("phase")), str(car != null), str(float(car.get("speed_kmh")) if car != null else -1.0)])
	if car == null:
		return
	if _phase == "wait":
		if int(_race.get("phase")) == 2:
			TouchInput.throttle_target = 1.0
		if float(car.get("speed_kmh")) > 80.0:
			_phase = "init"
			_t = 0.0
		return
	if _phase == "init":
		_t += dt
		TouchInput.steer_target = 1.0
		TouchInput.handbrake = _t < 0.35
		if _t > 0.9:
			_phase = "hold"
			_t = 0.0
		return
	if _phase == "hold":
		_t += dt
		TouchInput.steer_target = 0.7
		TouchInput.handbrake = false
		if _t > 1.4 and _shots == 0:
			_shot("/tmp/drift_hold.png")
			_shots = 1
		if _t > 2.6:
			_shot("/tmp/drift_deep.png")
			get_tree().quit()

func _shot(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
	var car = _race.get("player_car")
	var st: String = "?"
	if car != null and car.drift != null:
		st = "drifting=%s slip=%.1fdeg grip=%.2f" % [str(car.drift.is_drifting), rad2deg(car.drift.slip_d), car.drift.grip_blend]
	print("[rig] shot %s %s speed=%.0f" % [path, st, float(car.get("speed_kmh")) if car != null else 0.0])
