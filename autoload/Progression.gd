extends Node

const XP_PER_LEVEL: int = 1000
const MAX_UPGRADE_STAGE: int = 5
const UPGRADE_COSTS: Array = [1200, 2400, 4200, 6800, 10500]
const RANK_PER_STAGE: int = 45
# The six parts in the garage tuning screen. These are the stages that raise a car's rank.
const TUNING_KEYS: Array = ["engine", "turbo", "gearbox", "brakes", "tires", "suspension"]

func get_credits() -> int:
	return int(Save.data.get("credits", 0))

func get_xp() -> int:
	return int(Save.data.get("xp", 0))

func get_level() -> int:
	return int(Save.data.get("level", 1))

func is_car_unlocked(car_id: String) -> bool:
	var unlocked: Array = Save.data.get("unlocked_cars", [])
	return unlocked.has(car_id)

func get_blueprints(car_id: String) -> int:
	var bps: Dictionary = Save.data.get("blueprints", {})
	return int(bps.get(car_id, 0))

func add_blueprints(car_id: String, count: int, required: int) -> bool:
	var bps: Dictionary = Save.data.get("blueprints", {})
	var next_bp: int = int(bps.get(car_id, 0)) + max(0, count)
	bps[car_id] = next_bp
	Save.data["blueprints"] = bps
	var newly_unlocked: bool = false
	if required > 0 and next_bp >= required and not is_car_unlocked(car_id):
		var unlocked: Array = Save.data.get("unlocked_cars", [])
		unlocked.append(car_id)
		Save.data["unlocked_cars"] = unlocked
		newly_unlocked = true
	Save.save_game()
	return newly_unlocked

func get_upgrade_stage(car_id: String, stat_key: String) -> int:
	var upg: Dictionary = Save.data.get("upgrades", {})
	var car_u: Dictionary = upg.get(car_id, {})
	return int(car_u.get(stat_key, 0))

func get_upgrade_cost(current_stage: int) -> int:
	if current_stage >= MAX_UPGRADE_STAGE:
		return -1
	return int(UPGRADE_COSTS[clamp(current_stage, 0, UPGRADE_COSTS.size() - 1)])

func purchase_upgrade(car_id: String, stat_key: String) -> bool:
	var stage: int = get_upgrade_stage(car_id, stat_key)
	var cost: int = get_upgrade_cost(stage)
	if cost < 0 or get_credits() < cost:
		return false
	Save.data["credits"] = get_credits() - cost
	var upg: Dictionary = Save.data.get("upgrades", {})
	if not upg.has(car_id):
		upg[car_id] = {}
	upg[car_id][stat_key] = stage + 1
	Save.data["upgrades"] = upg
	Save.save_game()
	return true

func get_effective_rank(car: CarData) -> int:
	# All six tuning parts count, so what he buys in the garage raises the number the
	# career uses to decide whether an event is within reach.
	var total_stages: int = 0
	for k in TUNING_KEYS:
		total_stages += get_upgrade_stage(car.id, k)
	return car.rank + total_stages * RANK_PER_STAGE

# Credits bonus for racing under the recommended rank: the car is outgunned, so the
# payout carries the difference. Tuning the car up trades that bonus for a bigger rank.
func underdog_multiplier(event_id: String) -> float:
	if event_id == "":
		return 1.0
	var path: String = "res://data/events/%s.tres" % event_id
	if not ResourceLoader.exists(path):
		return 1.0
	var ev = load(path)
	if ev == null:
		return 1.0
	var rec: int = int(ev.recommended_rank)
	if rec <= 0:
		return 1.0
	var car = load(Game.selected_car_path)
	if car == null:
		return 1.0
	var mine: int = get_effective_rank(car)
	if mine + 300 <= rec:
		return 1.25
	if mine + 120 <= rec:
		return 1.10
	return 1.0

func get_car_customization(car_id: String) -> Dictionary:
	var cust: Dictionary = Save.data.get("customization", {})
	var c: Dictionary = cust.get(car_id, {})
	return {
		"paint_hex": str(c.get("paint_hex", Save.data.get("car_paint", "#D4AF37"))),
		"paint_type": int(c.get("paint_type", 0)),
		"rim_style": int(c.get("rim_style", 0)),
		"decal_style": int(c.get("decal_style", 0)),
		"underglow_hex": str(c.get("underglow_hex", "")),
		"nitro_hex": str(c.get("nitro_hex", "#E8761A")),
		"kit": int(c.get("kit", 0))
	}

func save_car_customization(car_id: String, cfg: Dictionary) -> void:
	var cust: Dictionary = Save.data.get("customization", {})
	cust[car_id] = cfg
	Save.data["customization"] = cust
	Save.data["car_paint"] = str(cfg.get("paint_hex", "#D4AF37"))
	Save.save_game()

func award_race_rewards(position: int, stunts_count: int, takedowns_count: int, event_id: String = "") -> Dictionary:
	var base_credits: int = max(250, (9 - position) * 350)
	var bonus_credits: int = stunts_count * 120 + takedowns_count * 250
	var mult: float = underdog_multiplier(event_id)
	var total_credits: int = int(round(float(base_credits + bonus_credits) * mult))
	var gained_xp: int = max(150, (9 - position) * 140) + takedowns_count * 80
	var stars: int = 3 if position == 1 else (2 if position <= 3 else 1)

	Save.data["credits"] = get_credits() + total_credits
	Save.data["xp"] = get_xp() + gained_xp
	Save.data["level"] = 1 + int(Save.data["xp"] / XP_PER_LEVEL)
	if event_id != "":
		var cs: Dictionary = Save.data.get("career_stars", {})
		cs[event_id] = max(int(cs.get(event_id, 0)), stars)
		Save.data["career_stars"] = cs
	Save.save_game()

	return {
		"credits": total_credits,
		"xp": gained_xp,
		"stars": stars,
		"new_level": Save.data["level"],
		"underdog": mult
	}


# ---- career stars -----------------------------------------------------------

func get_event_stars(event_id: String) -> int:
	var cs: Dictionary = Save.data.get("career_stars", {})
	return int(cs.get(event_id, 0))

func set_event_stars(event_id: String, stars: int) -> bool:
	var cs: Dictionary = Save.data.get("career_stars", {})
	if int(cs.get(event_id, 0)) >= stars:
		return false
	cs[event_id] = stars
	Save.data["career_stars"] = cs
	Save.save_game()
	return true

func get_total_career_stars() -> int:
	var stars_map: Dictionary = Save.data.get("career_stars", {})
	var total: int = 0
	for k in stars_map.keys():
		total += int(stars_map[k])
	return total

func chapter_stars(chapter: int, events: Array) -> int:
	var total: int = 0
	for ev in events:
		if ev != null and ev.chapter == chapter:
			total += get_event_stars(ev.id)
	return total

# Chapter N opens once the player holds the stars the board asks for.
func chapter_unlocked(chapter: int, events: Array, stars_needed: int) -> bool:
	if chapter <= 1:
		return true
	var earned: int = 0
	for ev in events:
		if ev != null and ev.chapter < chapter:
			earned += get_event_stars(ev.id)
	return earned >= stars_needed

# One rule per star, in order. Returns 0..3.
func evaluate_stars(ev, result: Dictionary) -> int:
	if ev == null:
		return 0
	var pos: int = int(result.get("position", 99))
	var stunts: int = int(result.get("stunts", 0))
	var takedowns: int = int(result.get("takedowns", 0))
	var race_time: float = float(result.get("race_time", 99999.0))
	var stars: int = 0
	for rule in ev.star_rules:
		var parts: PoolStringArray = str(rule).split(":")
		if parts.size() != 2:
			continue
		var kind: String = parts[0]
		var need: float = float(parts[1])
		var ok: bool = false
		match kind:
			"finish":
				ok = float(pos) <= need
			"stunts":
				ok = float(stunts) >= need
			"takedowns":
				ok = float(takedowns) >= need
			"time":
				ok = race_time <= need
			"score":
				ok = float(int(result.get("mode_score", 0))) >= need
			"gates":
				ok = float(int(result.get("mode_gates", 0))) >= need
			"win":
				ok = str(result.get("mode_reason", "")) == "win"
		if ok:
			stars += 1
	return int(min(3, stars))

# Stars for the race just run, saved against its event.
func score_event(ev, result: Dictionary) -> int:
	if ev == null or ev.chapter <= 0:
		return 0
	var stars: int = evaluate_stars(ev, result)
	set_event_stars(ev.id, stars)
	return stars


# ---- championship points ----------------------------------------------------
# Best points per career event (the race's 25-18-15-... table by finish). The
# career total sums those bests, so re-running an event can only raise the table.
func record_event_points(event_id: String, points: int) -> int:
	if event_id == "":
		return 0
	var cp: Dictionary = Save.data.get("career_points", {})
	var best: int = max(int(cp.get(event_id, 0)), points)
	cp[event_id] = best
	Save.data["career_points"] = cp
	Save.save_game()
	return best

func get_event_points(event_id: String) -> int:
	var cp: Dictionary = Save.data.get("career_points", {})
	return int(cp.get(event_id, 0))

func get_total_career_points() -> int:
	var cp: Dictionary = Save.data.get("career_points", {})
	var total: int = 0
	for k in cp.keys():
		total += int(cp[k])
	return total

# ---- fans and reputation ----------------------------------------------------
# Fans are the crowd you pull in. They only go up, they come from what you did
# on track, and the reputation tier they buy you is what the career board and
# the rival duels read.

const REP_TIERS: Array = [0, 5000, 20000, 60000, 150000]
const REP_NAMES: Array = ["ROOKIE", "CONTENDER", "NAME", "STAR", "LEGEND"]

func get_fans() -> int:
	return int(Save.data.get("fans", 0))

func reputation_tier() -> int:
	var f: int = get_fans()
	var tier: int = 0
	for i in range(REP_TIERS.size()):
		if f >= int(REP_TIERS[i]):
			tier = i
	return tier

func reputation_name() -> String:
	return str(REP_NAMES[reputation_tier()])

func next_tier_fans() -> int:
	var tier: int = reputation_tier()
	if tier >= REP_TIERS.size() - 1:
		return int(REP_TIERS[REP_TIERS.size() - 1])
	return int(REP_TIERS[tier + 1])

# What a finished race is worth in fans. Stars count most, then contact, then place.
func fans_for_result(result: Dictionary, stars: int = 0) -> int:
	var pos: int = int(result.get("position", 99))
	var total: int = int(result.get("total_racers", 8))
	var stunts: int = int(result.get("stunts", 0))
	var takedowns: int = int(result.get("takedowns", 0))
	var gained: int = 120 * stars + 40 * stunts + 60 * takedowns + 15 * max(0, total - pos)
	if pos == 1:
		gained += 250
	return int(max(0, gained))

func add_fans(n: int) -> void:
	if n <= 0:
		return
	Save.data["fans"] = get_fans() + n
	Save.save_game()

# Credits multiplier from reputation: 5 percent per tier, capped at 1.2x.
func reputation_multiplier() -> float:
	return min(1.2, 1.0 + 0.05 * float(reputation_tier()))
