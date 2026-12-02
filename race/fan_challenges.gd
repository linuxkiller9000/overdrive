class_name FanChallenges
extends Node

var fans_earned: int = 0
var active_challenges: Array = [
	{"id": "stunts_2", "title": "Land 2 Stunts", "target": 2, "progress": 0, "reward_fans": 400, "done": false},
	{"id": "hits_2", "title": "Land 2 Power-Up Hits", "target": 2, "progress": 0, "reward_fans": 500, "done": false},
	{"id": "top_speed", "title": "Reach 280 KM/H", "target": 280, "progress": 0, "reward_fans": 350, "done": false}
]

func record_stunt() -> void:
	_advance("stunts_2", 1)

func record_powerup_hit() -> void:
	_advance("hits_2", 1)

func record_speed(kmh: float) -> void:
	for c in active_challenges:
		if c["id"] == "top_speed" and not c["done"] and kmh >= float(c["target"]):
			c["progress"] = int(c["target"])
			c["done"] = true
			fans_earned += int(c["reward_fans"])

func _advance(cid: String, delta_v: int) -> void:
	for c in active_challenges:
		if c["id"] == cid and not c["done"]:
			c["progress"] = int(c["progress"]) + delta_v
			if int(c["progress"]) >= int(c["target"]):
				c["done"] = true
				fans_earned += int(c["reward_fans"])
