extends Node
# Renders a race so a duel grid can be looked at. Dev harness, not shipped content.
# Assist mode holds the throttle, so the HUD shows a live speed and the field moves.
#   godot res://tools/duel_shot.tscn -- --event=ch2_06 --frames=110 --quality=medium --out=/downloads/duel.png
var _n: int = 0
var _frames: int = 110
var _out: String = "/downloads/duel.png"
var _race: Node = null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--event="): Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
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
	print("[duel_shot] event ", Game.selected_event_path, " quality ", Settings.quality_preset)

func _process(_d: float) -> void:
	_n += 1
	if _n == 8 and _race != null and _race.player_car != null:
		for r in _race.racers:
			print("[duel_shot] racer ", r.racer_name, " car ", str(r.car_data.id) if r.car_data != null else "none", " player ", r.is_player)
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		if _race != null and _race.player_car != null:
			print("[duel_shot] player speed ", int(round(_race.player_car.speed_kmh)), " km/h")
		print("[duel_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
