class_name ModeRules
extends Reference

const MODES: Array = [
	"Classic", "Combat", "Elimination", "Knockdown",
	"Infected", "Time Attack", "Gate Drift", "Rival 1v1"
]

var mode: String = "Combat"
var elimination_interval: float = 25.0
var elimination_timer: float = 25.0
var knockdown_duration: float = 90.0
var time_remaining: float = 90.0
var infected_racers: Array = []
var gate_drift_score: int = 0

func configure(mode_name: String) -> void:
	mode = mode_name
	elimination_timer = elimination_interval
	time_remaining = knockdown_duration
	infected_racers.clear()
	gate_drift_score = 0

func step_elimination(delta: float, ordered_racers: Array) -> ArcadeVehicle:
	if mode != "Elimination" or ordered_racers.size() <= 1:
		return null
	elimination_timer -= delta
	if elimination_timer <= 0.0:
		elimination_timer = elimination_interval
		return ordered_racers[ordered_racers.size() - 1]
	return null

func mark_infected(racer) -> void:
	if not infected_racers.has(racer):
		infected_racers.append(racer)

func is_infected(racer) -> bool:
	return infected_racers.has(racer)

func add_gate_drift_points(speed_kmh: float, is_drifting: bool) -> int:
	if mode != "Gate Drift" or not is_drifting:
		return 0
	var pts: int = int(max(100.0, speed_kmh * 2.5))
	gate_drift_score += pts
	return pts
