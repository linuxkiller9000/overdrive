extends Node

var current_phase: String = "phase-1"
var is_smoke_test: bool = false
var is_auto_race_test: bool = false
var selected_car_path: String = "res://data/cars/vortex_rs.tres"
var selected_track_path: String = "res://data/tracks/neon_district_a.tres"
var selected_event_path: String = "res://data/events/neon_district_quick.tres"
var last_race_results: Dictionary = {}
# Per player slot car and colour. Slot 0 is the player today; extra slots are
# where multiplayer seats will sit, so the garage picker and the race grid
# already read car + colour per slot instead of one global choice.
var edit_slot: int = 0
var player_slots: Array = []

func ensure_slots(n: int) -> void:
	while player_slots.size() < n:
		player_slots.append({"car_path": "", "paint_hex": ""})
	if player_slots.size() > 0 and str(player_slots[0].get("car_path", "")) == "":
		# The old procedural stand-in lives in data/cars; never race it when a real
		# roster car exists, the low-poly look is exactly what this game is not.
		var start: String = selected_car_path
		if start.find("res://data/cars/") >= 0:
			var Roster = load("res://core/car_roster.gd")
			var paths: Array = Roster.paths()
			if paths.size() > 0:
				start = str(paths[0])
		player_slots[0]["car_path"] = start
		selected_car_path = start

func slot_car(i: int) -> String:
	ensure_slots(i + 1)
	return str(player_slots[i].get("car_path", ""))

func slot_paint(i: int) -> String:
	ensure_slots(i + 1)
	return str(player_slots[i].get("paint_hex", ""))

func set_slot_car(i: int, path: String) -> void:
	ensure_slots(i + 1)
	player_slots[i]["car_path"] = path
	if i == 0:
		selected_car_path = path

func set_slot_paint(i: int, hex: String) -> void:
	ensure_slots(i + 1)
	player_slots[i]["paint_hex"] = hex
	if i == 0:
		Save.data["car_paint"] = hex

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg == "--auto-smoke-test":
			is_smoke_test = true
			print("[Game] Automated smoke test mode enabled.")
		elif arg == "--auto-race-test":
			is_auto_race_test = true
			print("[Game] Automated race test mode enabled.")
