extends Node

const TRACK_POOL: Array = [
	"res://data/tracks/neon_district_a.tres",
	"res://data/tracks/rainy_downtown_a.tres",
	"res://data/tracks/rainy_downtown_b.tres",
	"res://data/tracks/coastal_sunset_a.tres",
	"res://data/tracks/coastal_sunset_b.tres"
]
const MODE_POOL: Array = ["Combat", "Elimination", "Knockdown", "Infected", "Time Attack", "Gate Drift"]

static func get_daily_event(date_dict: Dictionary = {}) -> Dictionary:
	var d: Dictionary = OS.get_date() if date_dict.empty() else date_dict
	var seed_val: int = int(d.get("year", 2026)) * 10000 + int(d.get("month", 1)) * 100 + int(d.get("day", 1))
	var t_idx: int = seed_val % TRACK_POOL.size()
	var m_idx: int = (seed_val / 3) % MODE_POOL.size()
	return {
		"id": "daily_%d" % seed_val,
		"title": "DAILY %s CHALLENGE" % str(MODE_POOL[m_idx]).to_upper(),
		"mode": MODE_POOL[m_idx],
		"track": TRACK_POOL[t_idx],
		"reward_credits": 4500,
		"reward_fans": 800
	}

static func get_weekly_event(date_dict: Dictionary = {}) -> Dictionary:
	var d: Dictionary = OS.get_date() if date_dict.empty() else date_dict
	var week_bucket: int = int(d.get("year", 2026)) * 100 + (int(d.get("month", 1)) * 4 + int(d.get("day", 1)) / 7)
	var t_idx: int = week_bucket % TRACK_POOL.size()
	var m_idx: int = (week_bucket + 2) % MODE_POOL.size()
	return {
		"id": "weekly_%d" % week_bucket,
		"title": "WEEKLY %s GRAND PRIX" % str(MODE_POOL[m_idx]).to_upper(),
		"mode": MODE_POOL[m_idx],
		"track": TRACK_POOL[t_idx],
		"reward_credits": 14000,
		"reward_fans": 2500
	}
