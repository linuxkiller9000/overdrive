extends Node

const XP_PER_LEVEL: int = 1000
const MAX_UPGRADE_STAGE: int = 5
const UPGRADE_COSTS: Array = [1200, 2400, 4200, 6800, 10500]
const RANK_PER_STAGE: int = 45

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
	var total_stages: int = 0
	for k in ["top_speed", "acceleration", "handling", "nitro"]:
		total_stages += get_upgrade_stage(car.id, k)
	return car.rank + total_stages * RANK_PER_STAGE

func get_total_career_stars() -> int:
	var stars_map: Dictionary = Save.data.get("career_stars", {})
	var total: int = 0
	for k in stars_map.keys():
		total += int(stars_map[k])
	return total

func get_car_customization(car_id: String) -> Dictionary:
	var cust: Dictionary = Save.data.get("customization", {})
	var c: Dictionary = cust.get(car_id, {})
	return {
		"paint_hex": str(c.get("paint_hex", Save.data.get("car_paint", "#00E5FF"))),
		"paint_type": int(c.get("paint_type", 0)),
		"rim_style": int(c.get("rim_style", 0)),
		"decal_style": int(c.get("decal_style", 0)),
		"underglow_hex": str(c.get("underglow_hex", "#00E5FF")),
		"nitro_hex": str(c.get("nitro_hex", "#00E5FF"))
	}

func save_car_customization(car_id: String, cfg: Dictionary) -> void:
	var cust: Dictionary = Save.data.get("customization", {})
	cust[car_id] = cfg
	Save.data["customization"] = cust
	Save.data["car_paint"] = str(cfg.get("paint_hex", "#00E5FF"))
	Save.save_game()

func award_race_rewards(position: int, stunts_count: int, takedowns_count: int, event_id: String = "") -> Dictionary:
	var base_credits: int = max(250, (9 - position) * 350)
	var bonus_credits: int = stunts_count * 120 + takedowns_count * 250
	var total_credits: int = base_credits + bonus_credits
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
		"new_level": Save.data["level"]
	}
