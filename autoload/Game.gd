extends Node

var current_phase: String = "phase-1"
var is_smoke_test: bool = false
var is_auto_race_test: bool = false
var selected_car_path: String = "res://data/cars/vortex_rs.tres"
var selected_track_path: String = "res://data/tracks/neon_district_a.tres"
var selected_event_path: String = "res://data/events/neon_district_quick.tres"
var last_race_results: Dictionary = {}

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg == "--auto-smoke-test":
			is_smoke_test = true
			print("[Game] Automated smoke test mode enabled.")
		elif arg == "--auto-race-test":
			is_auto_race_test = true
			print("[Game] Automated race test mode enabled.")
