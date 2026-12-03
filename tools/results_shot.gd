extends Node
# Renders the results screen for a fake career race. Dev harness, not shipped content.
#   godot res://tools/results_shot.tscn -- --event=ch1_02 --pos=1 --out=/downloads/results.png
var _n: int = 0
var _out: String = "/downloads/results.png"
var _event: String = "ch1_02"
var _pos: int = 1

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--event="): _event = a.substr(8)
		if a.begins_with("--pos="): _pos = int(a.substr(6))
	var ev = null
	var d: Directory = Directory.new()
	if d.open("res://data/events") == OK:
		d.list_dir_begin(true, true)
		var fn: String = d.get_next()
		while fn != "":
			if fn.ends_with(".tres"):
				var e = load("res://data/events/" + fn)
				if e != null and str(e.id) == _event:
					ev = e
			fn = d.get_next()
		d.list_dir_end()
	if ev != null:
		Game.selected_event_path = ev.resource_path
	var result: Dictionary = {
		"position": _pos, "total_racers": 8, "race_time": 98.4,
		"stunts": 3, "takedowns": 1, "event_id": ev.id if ev != null else ""
	}
	var rewards: Dictionary = {"credits": 4200, "xp": 1150, "stars": 1}
	var fans: int = Progression.fans_for_result(result, 3)
	rewards["fans"] = fans
	rewards["reputation"] = Progression.reputation_name()
	if ev != null:
		var stars: int = Progression.evaluate_stars(ev, result)
		rewards["stars"] = stars
		rewards["career"] = true
		rewards["event_title"] = str(ev.title)
		rewards["total_stars"] = 12
	var fake: Array = []
	var names: Array = ["R. VEGA", "K. OSMAN", "T. BRANDT", "M. SORIA", "J. PARK", "L. FENN", "A. DIAZ", "S. ITO"]
	for i in range(8):
		fake.append({
			"pos": i + 1,
			"name": "YOU" if i == _pos - 1 else names[i],
			"is_player": i == _pos - 1,
			"lap": 3,
			"gap_m": 0.0 if i == 0 else 41.0 * float(i) + 18.0,
			"points": [25, 18, 15, 12, 10, 8, 6, 4][i]
		})
	result["standings"] = fake
	result["rewards"] = rewards
	Game.last_race_results = result
	add_child((load("res://ui/screens/Results.tscn") as PackedScene).instance())
	print("[results_shot] ", _event, " stars ", rewards.get("stars", -1))

func _process(_d: float) -> void:
	_n += 1
	if _n == 40:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		print("[results_shot] wrote ", _out, " err=", img.save_png(_out))
		get_tree().quit()
