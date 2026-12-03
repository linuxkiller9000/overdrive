class_name ModeController
extends Node
# Rules for the arcade modes. RaceManager owns one and steps it while the race is running.
# Elimination, Knockdown, Infected, Time Attack and Gate Drift live here; Classic, Combat and
# Duel keep the plain lap race, so `active` stays false for them and nothing below runs.
#
# EventData.mode_target / mode_seconds drive the numbers:
#   Elimination  - target unused, seconds unused (a car drops every ELIM_INTERVAL)
#   Knockdown    - target takedowns (default 3) inside mode_seconds (default 120)
#   Infected     - survive mode_seconds (default 75) clean, or infect the field if you are it
#   Time Attack  - laps decide the race; target is the par time in seconds (0 = par per lap)
#   Gate Drift   - target score (default 6000) inside mode_seconds (default 90)

signal finished(reason)

const S = preload("res://ui/components/ui_style.gd")

const MODES: Array = ["Elimination", "Knockdown", "Infected", "Time Attack", "Gate Drift"]

const ELIM_INTERVAL: float = 20.0
const ELIM_FIRST: float = 10.0
const KD_TARGET: int = 3
const KD_TIME: float = 120.0
const INF_TIME: float = 75.0
const INF_RADIUS: float = 5.0
const TA_PAR_PER_LAP: float = 55.0
const GD_TARGET: int = 6000
const GD_TIME: float = 90.0
const GD_GATE_BONUS: int = 500

var mode: String = "Classic"
var active: bool = false
var target: int = 0
var time_left: float = 0.0
var elapsed: float = 0.0
var interval: float = ELIM_INTERVAL
var out_timer: float = ELIM_FIRST
var next_out = null
var takedowns: int = 0
var score: int = 0
var gates: int = 0
var infected: Array = []
var par_time: float = 0.0

var _rm = null
var _done: bool = false
var _cp_seen: Dictionary = {}
var _markers: Dictionary = {}
var _flash: String = ""
var _flash_t: float = 0.0

static func default_target(m: String) -> int:
	if m == "Knockdown":
		return KD_TARGET
	if m == "Gate Drift":
		return GD_TARGET
	return 0

static func default_seconds(m: String) -> float:
	if m == "Knockdown":
		return KD_TIME
	if m == "Infected":
		return INF_TIME
	if m == "Gate Drift":
		return GD_TIME
	return 0.0

# Modes where the chequered flag is a lap count. The others end on their own clock.
func uses_laps() -> bool:
	return not (mode == "Elimination" or mode == "Knockdown" or mode == "Infected" or mode == "Gate Drift")

func setup(rm, ev) -> void:
	_rm = rm
	mode = "Classic"
	if ev == null or not MODES.has(str(ev.get("mode"))):
		active = false
		return
	mode = str(ev.get("mode"))
	active = true
	target = int(ev.get("mode_target"))
	if target <= 0:
		target = default_target(mode)
	var secs: float = float(ev.get("mode_seconds"))
	if secs <= 0.0:
		secs = default_seconds(mode)
	time_left = secs
	if mode == "Time Attack":
		var laps: int = int(ev.get("laps"))
		if laps <= 0:
			laps = 2
		par_time = float(target) if target > 0 else TA_PAR_PER_LAP * float(laps)
	Events.connect("takedown", self, "_on_takedown")

func _on_takedown(attacker, _victim) -> void:
	if not active or _rm == null or _rm.player_car == null:
		return
	if attacker == _rm.player_car:
		takedowns += 1
		if mode == "Knockdown":
			_flash = "TAKEDOWN %d / %d" % [takedowns, target]
			_flash_t = 1.4

# --- per-mode step -----------------------------------------------------------

func step(delta: float) -> void:
	if not active or _done:
		return
	elapsed += delta
	if _flash_t > 0.0:
		_flash_t -= delta
	match mode:
		"Elimination":
			_step_elimination(delta)
		"Knockdown":
			_step_knockdown(delta)
		"Infected":
			_step_infected(delta)
		"Gate Drift":
			_step_gate_drift(delta)

func _live() -> Array:
	var out: Array = []
	if _rm == null:
		return out
	for r in _rm.racers:
		if is_instance_valid(r) and not r.eliminated:
			out.append(r)
	return out

func _step_elimination(delta: float) -> void:
	var live: Array = _live()
	if live.size() <= 1:
		_end("win" if (live.size() == 1 and live[0] == _rm.player_car) else "lose")
		return
	var ordered: Array = PositionTracker.sort_racers(live)
	next_out = ordered[ordered.size() - 1]
	out_timer -= delta
	if out_timer <= 0.0:
		out_timer = interval
		_drop(next_out)

func _drop(car) -> void:
	if car == null or not is_instance_valid(car):
		return
	_flash = "%s OUT" % str(car.racer_name).to_upper()
	_flash_t = 2.2
	car.eliminate_for_good()
	if car == _rm.player_car:
		_end("lose")

func _step_knockdown(delta: float) -> void:
	time_left -= delta
	if takedowns >= target:
		_end("win")
		return
	if time_left <= 0.0:
		time_left = 0.0
		_end("lose")

func _step_infected(delta: float) -> void:
	time_left -= delta
	var live: Array = _live()
	if infected.empty() and live.size() > 1:
		# patient zero: an AI car, never the player
		for r in live:
			if r != _rm.player_car:
				infect(r)
				break
	for carrier in infected.duplicate():
		if not is_instance_valid(carrier) or carrier.eliminated:
			infected.erase(carrier)
			continue
		for other in live:
			if infected.has(other):
				continue
			var a: Vector3 = carrier.global_transform.origin
			var b: Vector3 = other.global_transform.origin
			a.y = 0.0
			b.y = 0.0
			if a.distance_to(b) <= INF_RADIUS:
				infect(other)
				_flash = "%s INFECTED" % str(other.racer_name).to_upper()
				_flash_t = 1.6
	if live.size() > 0 and infected.size() >= live.size():
		_end("win" if infected.has(_rm.player_car) else "lose")
		return
	if time_left <= 0.0:
		time_left = 0.0
		_end("win" if not infected.has(_rm.player_car) else "lose")

func _step_gate_drift(delta: float) -> void:
	time_left -= delta
	var p = _rm.player_car
	if p != null and is_instance_valid(p) and not p.is_wrecked:
		add_drift_score(p.speed_kmh, p.drift.is_drifting, delta)
		if _rm.lap_tracker != null:
			var idx: int = _rm.lap_tracker.next_checkpoint_index(p)
			if _cp_seen.has(p) and int(_cp_seen[p]) != idx:
				if p.drift.is_drifting:
					score += GD_GATE_BONUS
					gates += 1
					_flash = "GATE +%d" % GD_GATE_BONUS
					_flash_t = 1.4
			_cp_seen[p] = idx
	if score >= target:
		_end("win")
		return
	if time_left <= 0.0:
		time_left = 0.0
		_end("lose")

# The one place Gate Drift score goes up. Kept public so the dev harness can drive it with a
# known slide state when input simulation cannot latch one under llvmpipe.
func add_drift_score(speed_kmh: float, drifting: bool, delta: float) -> void:
	score += drift_points(speed_kmh, drifting, delta)

# Drift score per frame: only while the car is actually sliding, scaled by speed.
static func drift_points(speed_kmh: float, drifting: bool, delta: float) -> int:
	if not drifting:
		return 0
	return int(round(max(40.0, speed_kmh) * delta * 0.8))

func _end(reason: String) -> void:
	if _done:
		return
	_done = true
	emit_signal("finished", reason)

# --- infected bookkeeping ----------------------------------------------------

func infect(car) -> void:
	if car == null or not is_instance_valid(car) or infected.has(car):
		return
	infected.append(car)
	_set_marker(car, true)

func is_infected(car) -> bool:
	return infected.has(car)

func _set_marker(car, on: bool) -> void:
	if not on:
		if _markers.has(car):
			for m in _markers[car]:
				if is_instance_valid(m):
					m.queue_free()
			_markers.erase(car)
		return
	if _markers.has(car):
		return
	# A flat glow on the road under the car. Cheap, reads from the chase camera, and it never
	# covers the car itself the way a sphere around the body did.
	var made: Array = []
	made.append(_disc(car, 2.6, 0.30, Color(0.18, 0.95, 0.40, 0.42)))
	made.append(_disc(car, 4.4, 0.14, Color(0.10, 0.70, 0.30, 0.16)))
	_markers[car] = made

func _disc(car, radius: float, height: float, col: Color) -> MeshInstance:
	var mi: MeshInstance = MeshInstance.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 24
	cm.rings = 1
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	mat.albedo_color = col
	cm.material = mat
	mi.mesh = cm
	mi.translation = Vector3(0.0, 0.16 + height * 0.5, 0.0)
	car.add_child(mi)
	return mi

# --- HUD ---------------------------------------------------------------------

func clock(t: float) -> String:
	var v: float = max(0.0, t)
	var m: int = int(v) / 60
	return "%02d:%05.2f" % [m, fmod(v, 60.0)]

func readout() -> Dictionary:
	var d: Dictionary = {"line": "", "sub": "", "accent": S.TEXT, "warn": false}
	if not active:
		return d
	var player = _rm.player_car if _rm != null else null
	match mode:
		"Elimination":
			var live: Array = _live()
			var is_last: bool = next_out != null and next_out == player
			d["line"] = "NEXT OUT %d" % int(ceil(max(0.0, out_timer)))
			if next_out != null:
				d["sub"] = "%s IS LAST  ·  %d CARS LEFT" % [str(next_out.racer_name).to_upper(), live.size()]
			d["accent"] = S.RED if is_last else S.ORANGE
			d["warn"] = is_last
		"Knockdown":
			d["line"] = "TAKEDOWNS %d / %d" % [takedowns, target]
			d["sub"] = "%s LEFT" % clock(time_left)
			d["accent"] = S.GREEN if takedowns >= target else S.TEXT
			d["warn"] = time_left <= 10.0
		"Infected":
			var live2: Array = _live()
			if player != null and infected.has(player):
				d["line"] = "YOU ARE INFECTED"
				d["accent"] = S.RED
				d["warn"] = true
			else:
				d["line"] = "%d / %d INFECTED" % [infected.size(), live2.size()]
				d["accent"] = S.GREEN
			d["sub"] = "%s TO SURVIVE" % clock(time_left)
		"Time Attack":
			var t: float = elapsed
			d["line"] = clock(t)
			var diff: float = par_time - t
			d["sub"] = "PAR %s  ·  %s%s" % [clock(par_time), "+" if diff < 0.0 else "-", clock(abs(diff))]
			d["accent"] = S.RED if diff < 0.0 else S.CYAN
		"Gate Drift":
			d["line"] = "SCORE %d" % score
			d["sub"] = "TARGET %d  ·  %d GATES  ·  %s" % [target, gates, clock(time_left)]
			d["accent"] = S.ORANGE if score < target else S.GREEN
			d["warn"] = time_left <= 10.0
	if _flash_t > 0.0:
		d["sub"] = _flash
	return d

# --- result block for the results screen -------------------------------------

func result_extra() -> Dictionary:
	return {
		"mode": mode,
		"mode_score": score,
		"mode_target": target,
		"mode_takedowns": takedowns,
		"mode_gates": gates,
		"mode_infected": infected.size(),
		"mode_time": elapsed
	}
