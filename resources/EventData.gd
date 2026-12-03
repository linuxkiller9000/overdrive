class_name EventData
extends Resource
# One race event: a quick race, or a node on the career board.
# star_rules are checked against the race result, one rule per star, in order:
#   finish:N      player finished Nth or better
#   stunts:N      at least N stunts
#   takedowns:N   at least N takedowns
#   time:N        finished in N seconds or less

export(String) var id: String = "neon_district_quick"
export(String) var title: String = "Neon Rush"
export(String) var mode: String = "Classic"
export(int) var laps: int = 3
export(int) var ai_count: int = 7
export(int, 0, 2) var ai_skill: int = 1
export(int) var recommended_rank: int = 2400
export(String) var track_resource_path: String = "res://data/tracks/neon_district_a.tres"

# career
export(int) var chapter: int = 0
export(PoolStringArray) var star_rules: PoolStringArray = PoolStringArray(["finish:1", "finish:2", "finish:3"])
export(int) var reward_credits: int = 1200
export(int) var reward_xp: int = 400
export(String) var blueprint_car: String = ""
export(String) var car_class: String = ""
export(String) var desc: String = ""
export(String) var rival_id: String = ""

# mode numbers: Knockdown = takedowns, Gate Drift = score, Time Attack = par seconds.
# mode_seconds is the clock for Knockdown, Infected and Gate Drift. 0 = the mode default.
export(int) var mode_target: int = 0
export(float) var mode_seconds: float = 0.0
