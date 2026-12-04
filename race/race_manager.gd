class_name RaceManager
extends Spatial

const Roster = preload("res://core/car_roster.gd")
const ModeCtl = preload("res://race/mode_controller.gd")

enum Phase { INTRO, COUNTDOWN, RACING, FINISHED }

onready var track = $NeonDistrict  # NeonDistrictBuilder or JaramaBuilder (same interface)
onready var chase_cam: ChaseCamera = $ChaseCamera
onready var hud = $RaceHUD
onready var post_fx: PostProcessStack = $PostProcess

var phase: int = Phase.INTRO
var racers: Array = []
var duel_vehicle = null
var duel_name: String = ""
var _duel_curve_len: float = 1.0
var player_car: ArcadeVehicle = null
# Split-screen seats. 1 is the normal single player race; 2-4 puts a view per seat on one
# screen, all in the race scene's own World.
var players: int = 1
var huds: Array = []          # one HUD per seat in split mode; empty means the single hud
var seat_cars: Array = []
var seat_views: Array = []
var lap_tracker: LapTracker
var _timer: float = 0.0
var race_time: float = 0.0
var total_laps: int = 3
var _ai_drivers: Array = []
var mode_ctl = null
var _mode_reason: String = ""

# One field is the truth for the scene a track runs on: track_scene_path, with scene_path accepted
# when it points at a track scene (older resources). A track that cannot load says so instead of
# silently racing on whatever scene Race.tscn shipped with.
func track_scene_for(td) -> String:
	if td == null:
		return ""
	var p: String = ""
	if ("track_scene_path" in td) and str(td.track_scene_path) != "":
		p = str(td.track_scene_path)
	elif ("scene_path" in td) and str(td.scene_path).begins_with("res://tracks/"):
		p = str(td.scene_path)
	return p

func _swap_track_if_needed() -> void:
	var path: String = Game.selected_track_path
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--track="):
			path = arg.split("=")[1]
	var td = load(path)
	var want: String = track_scene_for(td)
	if want == "":
		if td != null:
			push_warning("[Track] %s has no track scene, keeping the default" % str(td.id))
		return
	if track != null and str(track.filename) == want:
		return   # already racing on this scene: never rebuild it underneath a live race
	var scn: PackedScene = load(want) as PackedScene
	if scn == null:
		push_error("[Track] %s points at a scene that will not load: %s" % [str(td.id), want])
		return
	var old: Node = $NeonDistrict
	remove_child(old)
	old.queue_free()
	var nt: Node = scn.instance()
	# the scene, the racing line, the checkpoints and the grid all have to come from this one node,
	# or the minimap, the AI route and the lap counter end up on different tracks
	if not ("racing_path" in nt) or not ("checkpoints" in nt) or not ("grid_transforms" in nt):
		push_error("[Track] %s is not race ready (no racing line / checkpoints / grid): %s" % [str(td.id), want])
		nt.queue_free()
		return
	nt.name = "NeonDistrict"
	add_child(nt)
	move_child(nt, 0)
	track = nt
	print("[Track] racing on ", want, " from ", str(td.id))

func _apply_shadow_setting() -> void:
	for i in range(3):
		yield(get_tree(), "idle_frame")
	Settings.apply_shadow_quality(track)

func _ready() -> void:
	_swap_track_if_needed()
	# the track builder sets its own light in its _ready, which runs after this one: apply after it
	call_deferred("_apply_shadow_setting")
	lap_tracker = LapTracker.new()
	var ev: EventData = load(Game.selected_event_path) as EventData
	if ev != null:
		total_laps = ev.laps
	if Game.quick_laps > 0:
		total_laps = Game.quick_laps
	lap_tracker.total_laps = total_laps
	add_child(lap_tracker)

	var td_cam: TakedownCam = TakedownCam.new()
	add_child(td_cam)

	if track != null and ("racing_path" in track) and track.racing_path != null:
		_duel_curve_len = max(1.0, track.racing_path.curve.get_baked_length())
	_place_pickups()
	Events.connect("car_eliminated", self, "_on_car_eliminated")
	mode_ctl = ModeCtl.new()
	mode_ctl.name = "ModeController"
	add_child(mode_ctl)
	mode_ctl.setup(self, ev)
	if mode_ctl.active:
		mode_ctl.connect("finished", self, "_on_mode_finished")
		print("[Mode] ", mode_ctl.mode, " target ", mode_ctl.target, " clock ", mode_ctl.time_left)
		if hud != null and mode_ctl.mode == "Time Attack":
			hud.pos_label.visible = false   # there is nobody to be first of
		if hud != null and not mode_ctl.uses_laps():
			# the clock and the target decide these, so a lap count would be a lie
			hud.lap_label.visible = false
	var ai_n: int = ev.ai_count if ev != null else 7
	if Game.quick_ai > 0:
		ai_n = Game.quick_ai
	if mode_ctl.mode == "Time Attack":
		ai_n = 0   # the clock is the only opponent
	_spawn_grid(ai_n, ev.ai_skill if ev != null else 1)
	if get_tree().network_peer != null:
		# Online race: position sync for remote peers. Local race is untouched otherwise.
		var rs: Node = preload("res://net/race_sync.gd").new()
		rs.name = "RaceSync"
		add_child(rs)
	Audio.play_music("res://audio/music/race_overdrive_rush.wav")
	_start_countdown()

func _scan_roster(dir: String, out: Array) -> void:
	var d: Directory = Directory.new()
	if d.open(dir) != OK:
		return
	d.list_dir_begin(true, true)
	var n: String = d.get_next()
	while n != "":
		if d.current_is_dir():
			var tres: String = dir + "/" + n + "/" + n + ".tres"
			if ResourceLoader.exists(tres):
				out.append(tres)
		n = d.get_next()
	out.sort()

func _roster() -> Array:
	# Real models live in cars_generic (default) and cars_branded (optional, removable). Missing folders just give a shorter list.
	var r: Array = []
	_scan_roster("res://cars_generic", r)
	_scan_roster("res://cars_branded", r)
	return r

func _rival_for_current_event():
	if Game.selected_event_path == '' or not ResourceLoader.exists(Game.selected_event_path):
		return null
	var ev = load(Game.selected_event_path)
	if ev == null or str(ev.get('rival_id')) == '':
		return null
	var p: String = 'res://data/rivals/%s.tres' % str(ev.get('rival_id'))
	if not ResourceLoader.exists(p):
		return null
	return load(p)

# Grid slot of this device in an online race: host first, then the clients by peer id.
func _lan_grid_slot() -> int:
	if get_tree().network_peer == null:
		return 0
	var ids: Array = [1]
	for k in Net.peers.keys():
		if int(k) != 1 and not ids.has(int(k)):
			ids.append(int(k))
	ids.sort()
	var me: int = get_tree().get_network_unique_id()
	var idx: int = ids.find(me)
	return clamp(idx, 0, 7) if idx > 0 else 0

func _spawn_grid(ai_count: int, ai_skill: int) -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--players="):
			players = int(a.substr(10))
	var vehicle_scene: PackedScene = load("res://vehicle/Vehicle.tscn")
	var ai_names: Array = ["Viper", "Kestrel", "Nova", "DriftKing", "Pulse", "Spectre", "Apex"]
	var local_slot: int = _lan_grid_slot()
	var total_cars: int = min(8, max(ai_count + 1, local_slot + 1))
	var rival = _rival_for_current_event()
	for i in range(total_cars):
		var v: ArcadeVehicle = vehicle_scene.instance() as ArcadeVehicle
		v.is_player = (i < players)   # a split-screen seat is a player, not an AI car
		v.input_prefix = "" if i == 0 else ("p2_" if i == 1 else "p%d_" % (i + 1))
		v.racer_name = "YOU" if i == 0 else ai_names[(i - 1) % ai_names.size()]
		if i == 1 and rival != null:
			v.racer_name = str(rival.display_name)
		v.controls_enabled = false
		var roster: Array = _roster()
		# car and colour come from the slot table; unset slots fall back to the roster
		var cpath: String = Game.slot_car(i)
		for a in OS.get_cmdline_args():
			if a.begins_with("--car=") and i == 0:
				cpath = a.substr(6)
		if (cpath == "" or not ResourceLoader.exists(cpath)) and roster.size() > 0:
			cpath = roster[(i * 5 + 1) % roster.size()] if i > 0 else Game.selected_car_path
		if i == 1 and rival != null:
			var rc = Roster.find_by_id(str(rival.car_id))
			if rc != null:
				cpath = rc.resource_path
		var cd: Resource = load(cpath)
		if cd != null:
			v.car_data = cd
		add_child(v)
		var slot_hex: String = Game.slot_paint(i)
		if slot_hex != "":
			v.set_paint_color(Color(slot_hex))
		if i == 1 and rival != null:
			v.set_paint_color(Color(str(rival.paint_hex)))
		var tl = track.get("look")
		if tl != null:
			v.set_paint_recipe(tl.paint_emission_scale, tl.paint_metallic, tl.paint_saturation, tl.paint_value, tl.paint_hue_shift)
		v.road_curve = track.racing_path.curve
		# online: every human takes their own grid slot. Without this each peer's local car sat on slot
		# 0 and the remote avatar's solid body spawned inside it, which pushed the car through the road
		var slot: int = i
		if local_slot > 0:
			slot = local_slot if i == 0 else (0 if i == local_slot else i)
		if slot < track.grid_transforms.size():
			v.global_transform = track.grid_transforms[slot]
		racers.append(v)
		if i == 0:
			player_car = v
			chase_cam.target = v
		else:
			if i < players:
				continue   # a split-screen seat is a person, not an AI: no driver is attached
			var ai: AIDriver = AIDriver.new()
			var this_skill: int = ai_skill
			if i == 1 and rival != null:
				this_skill = int(rival.skill)
				duel_vehicle = v
				duel_name = str(rival.display_name)
			ai.setup(v, track.racing_path.curve, this_skill, rand_range(-3.2, 3.2))
			add_child(ai)
			_ai_drivers.append(ai)
	if players >= 2:
		_setup_split()

# One view per seat, all sharing this scene's World so the track and the whole field are
# drawn once. Each view gets its own ChaseCamera on its own car, so a frame proves the seat
# it belongs to is being driven.
func _setup_split() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var ss = (load("res://race/SplitScreen.tscn") as PackedScene).instance()
	# configure before it enters the tree so _ready builds the views once. Calling it a second
	# time left the first set of viewports queued for deletion but still returned by
	# get_children() in the same frame, so the seat references pointed at nodes that were about
	# to be freed and the visible views had no camera target at all.
	ss.shared_world = get_world()
	ss.player_count = players
	layer.add_child(ss)
	chase_cam.current = false
	if hud != null:
		hud.visible = false   # each seat draws its own, inside its own view
	var seat: int = 0
	for vc in ss.get_node("Grid").get_children():
		if seat >= racers.size():
			break
		var vp: Viewport = vc.get_child(0)
		for c in vp.get_children():
			if c is ChaseCamera:
				c.target = racers[seat]
		var h2 = (load("res://ui/hud/RaceHUD.tscn") as PackedScene).instance()
		h2.show_mirror = false   # before add_child: the seat HUD never builds the mirror
		vp.add_child(h2)
		h2.set_compact(true)
		huds.append(h2)
		seat_cars.append(racers[seat])
		seat_views.append(vp)
		seat += 1
	print("[Race] split screen ", players, " seats")

func seat_debug() -> void:
	for i in range(seat_cars.size()):
		var car = seat_cars[i]
		var vp: Viewport = seat_views[i]
		var cam_d: float = -1.0
		var cam_origin = Vector3.ZERO
		for c in vp.get_children():
			if c is ChaseCamera:
				cam_d = c.global_transform.origin.distance_to(car.global_transform.origin)
				cam_origin = c.global_transform.origin
		var mi: MeshInstance = null
		for n in car.get_children():
			mi = _find_mi(n)
			if mi != null:
				break
		var aabb: Vector3 = Vector3.ZERO
		if mi != null and mi.mesh != null:
			aabb = mi.mesh.get_aabb().size
		print("[seat] ", i, " car=", car.racer_name, " scale=", car.car_data.get("model_scale"), " aabb=", aabb, " camdist=", cam_d, " campos=", cam_origin, " carpos=", car.global_transform.origin)

func _find_mi(n: Node) -> MeshInstance:
	if n is MeshInstance:
		return n as MeshInstance
	for c in n.get_children():
		var r: MeshInstance = _find_mi(c)
		if r != null:
			return r
	return null

func _start_countdown() -> void:
	phase = Phase.COUNTDOWN
	_timer = 3.0
	Audio.play_sfx("res://audio/ui/countdown_beep.wav")

func _physics_process(delta: float) -> void:
	if phase == Phase.COUNTDOWN:
		_timer -= delta
		if hud != null:
			hud.set_countdown(int(ceil(_timer)))
			for h in huds:
				h.set_countdown(int(ceil(_timer)))
		if _timer <= 0.0:
			phase = Phase.RACING
			Audio.play_sfx("res://audio/ui/countdown_go.wav")
			if hud != null:
				hud.set_countdown(0)
			for r in racers:
				r.controls_enabled = true
			Events.emit_signal("race_started")
	elif phase == Phase.RACING:
		race_time += delta
		var curve: Curve3D = track.racing_path.curve
		var laps_end_race: bool = mode_ctl == null or not mode_ctl.active or mode_ctl.uses_laps()
		for r in racers:
			var finished: bool = lap_tracker.update_racer(r, track.checkpoints)
			if finished and r == player_car and laps_end_race:
				_finish_race()
				return
		var ordered: Array = PositionTracker.sort_racers(racers)
		var player_pos: int = ordered.find(player_car) + 1
		for ai in _ai_drivers:
			ai.set_rubberband(player_car.race_progress - ai.vehicle.race_progress)
		for k in range(huds.size()):
			var seat_car = seat_cars[k]
			var pos_k: int = ordered.find(seat_car) + 1
			huds[k].set_map_data(curve, racers, seat_car)
			huds[k].update_hud(seat_car, pos_k, racers.size(), total_laps, race_time, RespawnHelper.is_wrong_way(seat_car, curve))
		if hud != null and hud.visible:
			hud.set_map_data(curve, racers, player_car)
			if duel_vehicle != null and is_instance_valid(duel_vehicle):
				# distance along the racing line, plus whole laps, in metres
				var p_off: float = curve.get_closest_offset(player_car.global_transform.origin)
				var r_off: float = curve.get_closest_offset(duel_vehicle.global_transform.origin)
				var lap_gap: int = int(player_car.current_lap) - int(duel_vehicle.current_lap)
				var gap_m: float = (p_off - r_off) + float(lap_gap) * _duel_curve_len
				hud.set_duel(duel_name, gap_m)
			hud.update_hud(player_car, player_pos, racers.size(), total_laps, race_time, RespawnHelper.is_wrong_way(player_car, curve))
		if mode_ctl != null and mode_ctl.active:
			mode_ctl.step(delta)
			if phase != Phase.RACING:
				return
			if hud != null:
				hud.set_mode_readout(mode_ctl.readout())
		if post_fx != null:
			if is_instance_valid(post_fx):
				post_fx.update_speed_effects(player_car.speed_kmh / max(1.0, player_car.car_data.top_speed_kmh), player_car.nitro.state != NitroSystem.State.IDLE)

# A mode rule ended the race (last car standing, clock out, target hit).
func _on_mode_finished(reason: String) -> void:
	if phase != Phase.RACING:
		return
	_mode_reason = reason
	_finish_race()

func _finish_race() -> void:
	phase = Phase.FINISHED
	var ordered: Array = PositionTracker.sort_racers(racers)
	var pos: int = ordered.find(player_car) + 1
	var ev: EventData = null
	if Game.selected_event_path != "" and ResourceLoader.exists(Game.selected_event_path):
		ev = load(Game.selected_event_path) as EventData
	var standings: Array = _build_standings(ordered)
	var pts: int = int(standings[pos - 1].get("points", 0)) if pos - 1 < standings.size() else 0
	var result: Dictionary = {
		"position": pos,
		"total_racers": racers.size(),
		"points": pts,
		"standings": standings,
		"race_time": race_time,
		"stunts": player_car.stunts_count,
		"takedowns": player_car.takedowns_count,
		"event_id": ev.id if ev != null else ""
	}
	var career: bool = ev != null and int(ev.chapter) > 0
	var event_stars: int = 0
	if career:
		event_stars = Progression.score_event(ev, result)
	var rewards: Dictionary = Progression.award_race_rewards(pos, player_car.stunts_count, player_car.takedowns_count)
	var fans: int = Progression.fans_for_result(result, event_stars)
	Progression.add_fans(fans)
	rewards["fans"] = fans
	rewards["reputation"] = Progression.reputation_name()
	if career:
		Progression.record_event_points(ev.id, pts)
		rewards["stars"] = event_stars
		rewards["career"] = true
		rewards["event_title"] = str(ev.title)
		rewards["total_stars"] = Progression.get_total_career_stars()
		rewards["points"] = pts
		rewards["total_points"] = Progression.get_total_career_points()
	if mode_ctl != null and mode_ctl.active:
		var extra: Dictionary = mode_ctl.result_extra()
		for k in extra.keys():
			result[k] = extra[k]
		result["mode_reason"] = _mode_reason
	result["rewards"] = rewards
	Game.last_race_results = result
	# Let the finish land before the board comes up: banner on the HUD, cars roll on.
	if hud != null and hud.visible:
		hud.show_finish(pos)
	yield(get_tree().create_timer(3.0), "timeout")
	SceneLoader.change_scene("res://ui/screens/Results.tscn")

# Power-up pickups: groups of 3 across the road along the racing line, all 8 types cycled.
# The gap is recorded in metres, not seconds: the AI field has not finished when the
# player crosses the line, so any time gap here would be invented. Metres is honest and
# it is the unit the HUD already speaks.
# Championship points for the finishing order. Standard 25-18-15-12-10-8-6-4-2-1
# until the real scoring rules are decided; shown on the results standings list.
const POINTS_TABLE := [25, 18, 15, 12, 10, 8, 6, 4, 2, 1]

func _build_standings(ordered: Array) -> Array:
	var out: Array = []
	if ordered.size() == 0:
		return out
	var leader_progress: float = float(ordered[0].race_progress)
	for i in range(ordered.size()):
		var r = ordered[i]
		if r == null:
			continue
		var gap: float = max(0.0, leader_progress - float(r.race_progress))
		out.append({
			"pos": i + 1,
			"name": str(r.racer_name),
			"is_player": bool(r.is_player),
			"lap": int(r.current_lap),
			"gap_m": gap,
			"points": POINTS_TABLE[i] if i < POINTS_TABLE.size() else 0
		})
	return out

func _place_pickups() -> void:
	if track == null or not ("racing_path" in track) or track.racing_path == null:
		return
	var curve: Curve3D = track.racing_path.curve
	var total: float = curve.get_baked_length()
	if total < 400.0:
		return
	var ids: Array = PowerUpInventory.ALL_IDS
	var spacing: float = 260.0
	var off: float = 180.0
	var n: int = 0
	var xf: Transform = track.racing_path.global_transform
	while off < total - 120.0:
		var p0: Vector3 = curve.interpolate_baked(off, true)
		var p1: Vector3 = curve.interpolate_baked(min(off + 6.0, total), true)
		var fwd: Vector3 = (p1 - p0)
		fwd.y = 0.0
		if fwd.length() < 0.01:
			off += spacing
			continue
		fwd = fwd.normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		for k in range(-1, 2):
			var pu: PowerUpPickup = PowerUpPickup.new()
			pu.powerup_id = str(ids[(n * 3 + k + 1) % ids.size()])
			add_child(pu)
			pu.global_transform = Transform(Basis(), xf.xform(p0 + right * (float(k) * 3.4) + Vector3.UP * 1.1))
		n += 1
		off += spacing
	print("[Pickups] placed ", n * 3, " in ", n, " groups over ", int(total), " m")

# Respawn off: an eliminated player ends the race (results screen), eliminated AI cars stay on track as wrecks.
func _on_car_eliminated(car) -> void:
	if car == player_car and phase == Phase.RACING:
		yield(get_tree().create_timer(1.5), "timeout")
		if phase == Phase.RACING:
			_finish_race()
