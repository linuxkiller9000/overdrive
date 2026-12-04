extends Reference
# Per-car tuning: the six parts a driver buys one stage at a time. Stages live in the
# save under "upgrades" keyed by car id (autoload/Progression.gd), so every car keeps its
# own build. The player's car gets a private copy of its CarData with the stages applied;
# the shared .tres is never mutated.
#
# Part -> what it changes in the physics:
#   ENGINE      max_engine_force +8% a stage, top speed +1%
#   TURBO       nitro capacity +12% a stage, engine force +3%
#   GEARBOX     top speed +3.5% a stage
#   BRAKES      brake_force +10% a stage
#   TIRES       drift grip and steering angle +5% / +3% a stage
#   SUSPENSION  stiffness +6%, damping +7% a stage

const PARTS: Array = [
	{"key": "engine", "label": "ENGINE", "blurb": "MORE FORCE", "max": 5},
	{"key": "turbo", "label": "TURBO", "blurb": "BOOST PRESSURE", "max": 5},
	{"key": "gearbox", "label": "GEARBOX", "blurb": "TOP SPEED", "max": 5},
	{"key": "brakes", "label": "BRAKES", "blurb": "STOPPING POWER", "max": 5},
	{"key": "tires", "label": "TIRES", "blurb": "GRIP AND ANGLE", "max": 5},
	{"key": "suspension", "label": "SUSPENSION", "blurb": "STABILITY", "max": 5},
]

static func part(key: String) -> Dictionary:
	for p in PARTS:
		if str(p["key"]) == key:
			return p
	return {}

static func stage(car_id: String, key: String) -> int:
	var root: Node = Engine.get_main_loop().root if Engine.get_main_loop() != null else null
	var prog: Node = root.get_node_or_null("Progression") if root != null else null
	if prog == null:
		return 0
	return int(prog.get_upgrade_stage(car_id, key))

# Applies every part's stages to a copy of the car data.
static func apply(cd, car_id: String):
	if cd == null:
		return null
	var out = cd.duplicate()
	var e: int = stage(car_id, "engine")
	out.max_engine_force *= 1.0 + 0.08 * e
	out.top_speed_kmh *= 1.0 + 0.01 * e
	var t: int = stage(car_id, "turbo")
	out.nitro_capacity *= 1.0 + 0.12 * t
	out.max_engine_force *= 1.0 + 0.03 * t
	var g: int = stage(car_id, "gearbox")
	out.top_speed_kmh *= 1.0 + 0.035 * g
	var b: int = stage(car_id, "brakes")
	out.brake_force *= 1.0 + 0.10 * b
	var ti: int = stage(car_id, "tires")
	out.drift_slip_factor *= 1.0 + 0.05 * ti
	out.max_steer_deg *= 1.0 + 0.03 * ti
	var s: int = stage(car_id, "suspension")
	out.suspension_stiffness *= 1.0 + 0.06 * s
	out.suspension_damping *= 1.0 + 0.07 * s
	return out

# One line per part for the tuning screen: what the next stage buys.
static func effect_text(key: String, stg: int) -> String:
	var pct: float = 0.0
	match key:
		"engine":
			pct = 8.0
		"turbo":
			pct = 12.0
		"gearbox":
			pct = 3.5
		"brakes":
			pct = 10.0
		"tires":
			pct = 5.0
		"suspension":
			pct = 6.0
	return "+%.1f%% PER STAGE" % pct if stg < 5 else "MAXED"
