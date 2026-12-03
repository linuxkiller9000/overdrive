extends Node
# Dev capture: real race, real chase cam, bot driving. Once RACING, force real
# FX states on the player (shield timer, shockwave nitro) and a takedown burst on
# the AI car ahead, then capture two frames. --tag=NAME names the output files.
var _race: Node = null
var _frames: int = 0
var _armed: bool = false
var _shots: int = 0
var _tag: String = "racefx"
var _stuck: int = 0
var _boom: bool = true

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="):
			Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
		elif a.begins_with("--tag="):
			_tag = a.substr(6)
		elif a == "--no-boom":
			_boom = false
	if ResourceLoader.exists(Game.selected_event_path):
		var ev0 = load(Game.selected_event_path)
		if ev0 != null and str(ev0.get("track_resource_path")) != "":
			Game.selected_track_path = str(ev0.track_resource_path)
	Game.quick_laps = 1
	Game.quick_ai = 1
	Settings.assist_mode = true
	Engine.time_scale = 6.0
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	var h: Node = _race.get_node_or_null("RaceHUD")
	if h != null:
		h.set("show_mirror", false)
	add_child(_race)

func _physics_process(_dt: float) -> void:
	if _race == null:
		return
	_frames += 1
	var phase: int = int(_race.get("phase"))
	if phase != 2:
		return
	_armed = true
	var car = _race.get("player_car")
	if car == null:
		return
	# pin the real FX states: shield on, shockwave nitro burning
	car.inventory.shield_timer = 30.0
	car.nitro.amount = 100.0
	car.nitro.state = NitroSystem.State.NORMAL
	# unstick: assist sometimes noses into the chicane wall
	if float(car.get("speed_kmh")) < 3.0:
		_stuck += 1
	else:
		_stuck = 0
	if _stuck > 150:
		_stuck = 0
		car.respawn_at(car.get("_last_safe_transform"))
	# takedown burst on the AI whenever it is close ahead, every ~1.3s
	_shots += 1
	for r in _race.get("racers"):
		if _boom and r != car and _shots % 80 == 40:
			var d: float = (r.global_transform.origin - car.global_transform.origin).length()
			if d < 45.0:
				r.fx.trigger_explosion()
	if _shots % 40 == 20:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/%s_%d.png" % [_tag, _shots])
	if _shots >= 240:
		get_tree().quit()
