extends Node
# Dev render rig (harness only, NEVER committed, never shipped).
#
#   godot --fixed-fps 60 --path . res://dev/track_view.tscn -- --track=res://data/tracks/<id>.tres \
#         --frame=N --out=/tmp/x [--peak=1] [--seed=N] [--quality=low|medium|high] \
#         [--speeds=1] [--fields=1] [--traffic_off=1] [--top=KMH] [--hold=KMH --hold_from=N]
#
# Notes that cost us a session each, see docs/RENDER-HARNESS-NOTES.md:
# - find_node("RaceManager") returns null here. Find the race manager by its non-null player_car.
# - runs are not reproducible frame for frame unless --seed is set, so a frame number from one run
#   means nothing in the next one. Measure and render in the same run (--peak).
# - do not hold speed by writing linear_velocity: it breaks ground contact and launches the car.

var _track: String = "res://data/tracks/desert_canyon_a.tres"
var _frame: int = 240
var _kenney: bool = false
var _kenney_done: bool = false
# dev harness only: Kenney Car Kit bodies, with their measured length and lowest point
const KENNEY_BODIES: Array = [
	["res://cars_kenney/sedan.glb", 2.55],
	["res://cars_kenney/taxi.glb", 2.75],
	["res://cars_kenney/van.glb", 2.75],
	["res://cars_kenney/suv.glb", 2.55],
	["res://cars_kenney/hatchback-sports.glb", 2.85],
	["res://cars_kenney/truck.glb", 2.95],
	["res://cars_kenney/police.glb", 2.90],
]
var _out: String = "/tmp/track_view"
var _n: int = 0
var _hold: float = 0.0
var _hold_from: int = 0
var _traffic_off: bool = false
var _traffic_done: bool = false
var _top: float = 0.0
var _top_done: bool = false
var _peak: bool = false
var _rivals: bool = false
var _drift: bool = false
var _probe: bool = false
var _noshadow: bool = false
var _norender: bool = false
var _poslog: bool = false
var _seq: int = 0
var _stall: bool = false
var _stall_name: String = ""
var _trace: bool = false
var _rv_samples: int = 0
var _rv_sum: float = 0.0
var _rv_max: float = 0.0
var _rv_zero_samples: int = 0
var _rv_ever_zero: Dictionary = {}
var _rv_car: Dictionary = {}
var _seed_val: int = 0
var _fields: bool = false
var _speeds: bool = false
var _quality: String = ""
var _car: Node = null
var _best_speed: float = -1.0
var _best_img: Image = null
var _best_frame: int = 0
var _peak_from: int = 300
var _warp_to: int = 0

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--hold="):
			_hold = float(a.substr(7))
		if a.begins_with("--hold_from="):
			_hold_from = int(a.substr(12))
		if a.begins_with("--traffic_off="):
			_traffic_off = true
		if a.begins_with("--top="):
			_top = float(a.substr(6))
		if a.begins_with("--seq="):
			_seq = int(a.substr(6))
		if a.begins_with("--noshadow="):
			_noshadow = true
		if a.begins_with("--poslog="):
			_poslog = true
		if a.begins_with("--norender="):
			_norender = true
		if a.begins_with("--probe="):
			_probe = true
		if a.begins_with("--drift="):
			_drift = true
		if a.begins_with("--rivals="):
			_rivals = true
		if a.begins_with("--warp_to="):
			_warp_to = int(a.substr(10))
		if a.begins_with("--peak_from="):
			_peak_from = int(a.substr(12))
		if a.begins_with("--peak="):
			_peak = true
		if a.begins_with("--seed="):
			_seed_val = int(a.substr(7))
		if a.begins_with("--trace="):
			_trace = true
		if a.begins_with("--stall="):
			_stall = true
		if a.begins_with("--stall_name="):
			_stall_name = a.substr(13)
		if a.begins_with("--fields="):
			_fields = true
		if a.begins_with("--speeds="):
			_speeds = true
		if a.begins_with("--kenney="):
			_kenney = (a.substr(9) == "1")
		if a.begins_with("--quality="):
			_quality = a.substr(10)
			if _quality == "medium":
				Settings.quality_preset = Settings.PRESET_MEDIUM
			elif _quality == "high":
				Settings.quality_preset = Settings.PRESET_HIGH
			else:
				Settings.quality_preset = Settings.PRESET_LOW
			print("[view] particle budget %d (%s)" % [Settings.get_particle_budget(), _quality])
	# harness only: pin the RNG so two runs of the same build behave the same, and so the three particle
	# tiers can be rendered at the same frame and speed. Must run after the argument loop and before the
	# race spawns.
	if _seed_val != 0:
		seed(_seed_val)
		print("[view] rng seed %d" % _seed_val)
	# harness only: no pixels wanted, only the simulation. Rasterising 8 cars of 10k-200k tris on
	# llvmpipe costs about 0.25 s a frame here, which puts a 1500-frame pace measurement out of reach.
	if _norender:
		VisualServer.render_loop_enabled = false
		print("[view] render loop disabled, simulation only")
	# harness only: warp. Same switch as --norender, but it goes back on at the frame of interest, so a
	# frame an hour into a race can be captured without paying to draw the hour. Must be set here, in
	# _ready, before the race scene is added: setting it later from _process does not take effect.
	if _warp_to > 0 and not _norender:
		VisualServer.render_loop_enabled = false
		print("[view] warping to frame %d with the render loop off" % _warp_to)
	var td = load(_track)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	print("[view] track=%s scene=%s" % [_track, str(td.track_scene_path) if td != null else "?"])
	add_child((load("res://race/Race.tscn") as PackedScene).instance())

# harness only: where a stopped rival is, in world x/z and in metres along the racing line.
func cy_origin_x(n: Node) -> float:
	return (n as Spatial).global_transform.origin.x

func cy_origin_z(n: Node) -> float:
	return (n as Spatial).global_transform.origin.z

func curve_offset_of(n: Node) -> float:
	var rp: Node = _find_racing_line(get_tree().get_root())
	if rp == null or rp.get("curve") == null:
		return -1.0
	return float(rp.get("curve").get_closest_offset((n as Spatial).global_transform.origin))

func _find_racing_line(n: Node) -> Node:
	if str(n.name) == "RacingLine" and n.get("curve") != null:
		return n
	for c in n.get_children():
		var r: Node = _find_racing_line(c)
		if r != null:
			return r
	return null

# harness only: find the race manager by its non-null player_car property, not by node name.
func _find_rm(n: Node) -> Node:
	if n.get("player_car") != null:
		return n
	for c in n.get_children():
		var r: Node = _find_rm(c)
		if r != null:
			return r
	return null

# harness only: every car in the tree, found by the speed_kmh property, so the field can be sampled in
# one instant. Used to count how often the AI field stops and whether it recovers.
func _collect_cars(n: Node, out: Array) -> void:
	if n.get("speed_kmh") != null:
		out.append(n)
	for c in n.get_children():
		_collect_cars(c, out)

# harness only: last-resort fallback. This returns an AI car, not necessarily the player, which is how a
# silent fallback once held the wrong car. Only used when the race manager lookup fails, and it prints.
func _find_speed(n: Node) -> Node:
	if n.get("speed_kmh") != null:
		return n
	for c in n.get_children():
		var r: Node = _find_speed(c)
		if r != null:
			return r
	return null

func _player() -> Node:
	var rm: Node = _find_rm(get_tree().get_root())
	if rm != null and rm.get("player_car") != null:
		return rm.get("player_car")
	return null

func _clear_aniso(n: Node) -> void:
	# render-harness only: software GL emulates anisotropic filtering at 3 to 10x frame cost,
	# so OVERDRIVE_NOANISO=1 clears it on every albedo texture for our own renders.
	# dev/ is not in the shipped pak, the game never reads this variable.
	if n is MeshInstance:
		var mi: MeshInstance = n
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for k in range(mi.mesh.get_surface_count()):
				mats.append(mi.mesh.surface_get_material(k))
		for m in mats:
			if m is SpatialMaterial and m.albedo_texture != null:
				m.albedo_texture.flags = m.albedo_texture.flags & ~8
	for c in n.get_children():
		_clear_aniso(c)

func _kill_traffic(n: Node, keep: Node) -> void:
	# harness only: every car except the player goes invisible and stops colliding. Physics and race
	# logic are untouched.
	if n != keep and n.get("speed_kmh") != null:
		if n is PhysicsBody:
			var pb: PhysicsBody = n
			pb.collision_layer = 0
			pb.collision_mask = 0
		if n is Spatial:
			var sp: Spatial = n
			sp.visible = false
	for c in n.get_children():
		_kill_traffic(c, keep)

func _process(_d: float) -> void:
	_n += 1
	# harness only: warp. Skip drawing until the frame of interest, so a single frame an hour into a
	# race can be captured without paying for the hour. The simulation is untouched.
	if _warp_to > 0 and _n == _warp_to:
		VisualServer.render_loop_enabled = true
		print("[view] render loop on at frame %d" % _n)
	var p: Node = _player()

	# harness only: speed profile of the player car.
	if _speeds and _n % 30 == 0:
		if p != null:
			print("[speed] frame %d %.1f km/h" % [_n, float(p.get("speed_kmh"))])
		else:
			print("[speed] frame %d player car not found" % _n)

	# harness only: force the player car's tyre FX on (drift smoke and skid marks) from frame 400,
	# by calling the car's own fx after its physics tick. Drift itself is not simulated.
	if _drift and _n > 400 and p != null:
		var cfx = p.get("fx")
		if cfx != null and float(p.get("speed_kmh")) > 30.0:
			cfx.debug_force_marking = true

	if _drift and _n == _frame:
		var sk: Array = get_tree().get_nodes_in_group("skid_marks")
		if sk.size() > 0:
			print("[skid] nodes %d segments_laid %d chunks %d streams %d" % [sk.size(), sk[0].segments_laid, sk[0]._chunks.size(), sk[0]._streams.size()])
		else:
			print("[skid] no SkidMarks node")

	if _noshadow and _n == 5:
		_lights_off(get_tree().get_root())

	# harness only: name every mesh near the camera whose bounds land in the right-edge box x 1270..1429, y 480..600.
	if _probe and _n == _frame:
		var cam: Camera = get_viewport().get_camera()
		var vs: Vector2 = get_viewport().get_visible_rect().size
		print("[probe] viewport %s camera %s" % [str(vs), str(cam.global_transform.origin)])
		var cl: Array = []
		_collect_cars(get_tree().get_root(), cl)
		for c in cl:
			var co: Vector3 = (c as Spatial).global_transform.origin
			var sp0: Vector2 = cam.unproject_position(co)
			print("[probe] car %s d=%.1f behind=%s screen=(%.0f,%.0f) speed=%.0f" % [str(c.name), cam.global_transform.origin.distance_to(co), str(cam.is_position_behind(co)), sp0.x / vs.x * 1429.0, sp0.y / vs.y * 804.0, float(c.get("speed_kmh"))])
		var hits: Array = []
		_probe_meshes(get_tree().get_root(), cam, vs, hits)
		hits.sort_custom(self, "_probe_sort")
		for h in hits.slice(0, 14):
			print("[probe] d=%.1f %s aabb_size=%s" % [h[0], h[1], str(h[2])])

	# harness only: field sample. Every car's speed in one instant, how many are stopped, the height of
	# each stopped car, and for the player the gap to the nearest car directly ahead.
	if _poslog and _n % 20 == 0 and _n > 0 and _n <= 200:
		var pcars: Array = []
		_collect_cars(get_tree().get_root(), pcars)
		var names: Array = []
		for c in pcars:
			names.append(str(c.name))
		names.sort()
		var line: String = "[pos] %d" % _n
		for nm in names:
			for c in pcars:
				if str(c.name) == nm:
					var o: Vector3 = (c as Spatial).global_transform.origin
					line += " %.3f,%.3f" % [o.x, o.z]
					break
		print(line)
	# harness only: per-car trace. Speed, pose, yaw rate, inputs and the nearest static hit ahead, so a
	# car can be followed into a corner instead of only sampled once it has already stopped.
	if _trace and _n >= 400 and _n % 5 == 0:
		var tc: Array = []
		_collect_cars(get_tree().get_root(), tc)
		for c in tc:
			if not (c is Spatial):
				continue
			if _stall_name != "" and str(c.name).find(_stall_name) < 0:
				continue
			var txf: Transform = (c as Spatial).global_transform
			var tfwd: Vector3 = -txf.basis.z
			var gnd2: int = 0
			var wh2 = c.get("wheels")
			if wh2 != null:
				for w2 in wh2:
					if bool(w2.get("is_grounded")):
						gnd2 += 1
			var hitstr: String = "-"
			var space: PhysicsDirectSpaceState = (c as Spatial).get_world().direct_space_state
			var fr: Vector3 = txf.origin + Vector3(0.0, 0.5, 0.0)
			var hr = space.intersect_ray(fr, fr + tfwd * 4.0, [c])
			if not hr.empty():
				var col = hr["collider"]
				hitstr = "%s d%.1f" % [str(col.name), fr.distance_to(hr["position"])]
			var lat: float = -1.0
			var rcv = c.get("road_curve")
			if rcv != null:
				var cp: Vector3 = rcv.get_closest_point(txf.origin)
				lat = Vector2(txf.origin.x - cp.x, txf.origin.z - cp.z).length()
			print("[trace] f%d %s spd %.1f pos(%.1f,%.1f) y %.2f av %.2f steer %.2f thr %.2f gnd %d lat %.1f fwd %s" % [
				_n, str(c.name), float(c.get("speed_kmh")), txf.origin.x, txf.origin.z, txf.origin.y,
				(c as RigidBody).angular_velocity.length(), float(c.get("steer_input")),
				float(c.get("throttle_input")), gnd2, lat, hitstr])

	# harness only: why a specific car is sitting still. Names the ground contact, the pose and the
	# inputs of any matching car below 6 km/h, so a standstill can be attributed instead of guessed.
	if _stall and _n % 10 == 0:
		var sc: Array = []
		_collect_cars(get_tree().get_root(), sc)
		for c in sc:
			if not (c is Spatial):
				continue
			if _stall_name != "" and str(c.name).find(_stall_name) < 0:
				continue
			var sp2: float = float(c.get("speed_kmh"))
			if sp2 > 6.0:
				continue
			var xf: Transform = (c as Spatial).global_transform
			var gnd: int = 0
			var wstr: String = ""
			var wh = c.get("wheels")
			if wh != null:
				for w in wh:
					var gw: bool = bool(w.get("is_grounded"))
					if gw:
						gnd += 1
					wstr += ("1" if gw else "0")
			var lv: Vector3 = (c as RigidBody).linear_velocity
			var av: Vector3 = (c as RigidBody).angular_velocity
			print("[stall] f%d %s spd %.1f pos(%.1f,%.1f) y %.2f up %.2f gnd %d/%s lv %.2f av %.2f thr %.2f brk %.2f hb %s wreck %s ctl %s" % [
				_n, str(c.name), sp2, xf.origin.x, xf.origin.z, xf.origin.y, xf.basis.y.y, gnd, wstr,
				lv.length(), av.length(), float(c.get("throttle_input")), float(c.get("brake_input")),
				str(c.get("handbrake_input")), str(c.get("is_wrecked")), str(c.get("controls_enabled"))])

	if _fields and _n % 30 == 0:
		var cars: Array = []
		_collect_cars(get_tree().get_root(), cars)
		var stopped: int = 0
		var detail: String = ""
		for c in cars:
			var sp: float = float(c.get("speed_kmh"))
			if sp < 1.0:
				stopped += 1
				detail += " %s@y%.1f" % [str(c.name), (c as Spatial).global_transform.origin.y]
		var gap: float = -1.0
		if p != null:
			var fwd: Vector3 = -(p as Spatial).global_transform.basis.z
			var po: Vector3 = (p as Spatial).global_transform.origin
			for c in cars:
				if c == p:
					continue
				var d: Vector3 = (c as Spatial).global_transform.origin - po
				var ahead: float = d.dot(fwd)
				var side: float = (d - fwd * ahead).length()
				if ahead > 0.0 and side < 3.0:
					if gap < 0.0 or ahead < gap:
						gap = ahead
		print("[field] frame %d cars %d stopped %d player_gap %.1f%s" % [_n, cars.size(), stopped, gap, detail])

	# harness only: rival-only field statistics. The player car in this rig is driven by the game's own
	# autopilot and stalls, so the player must not enter any AI pace measurement.
	if _rivals and _n > 300 and _n <= _frame:
		var rcars: Array = []
		_collect_cars(get_tree().get_root(), rcars)
		for c in rcars:
			if c == p:
				continue
			var rsp: float = float(c.get("speed_kmh"))
			var cname: String = str(c.name)
			var rec: Dictionary = _rv_car.get(cname, {"n": 0, "sum": 0.0, "max": 0.0, "zero": 0, "min_y": 9999.0, "car": "?"})
			if str(rec["car"]) == "?":
				var cd0 = c.get("car_data")
				if cd0 != null:
					rec["car"] = str(cd0.get("display_name")) + " " + str(cd0.get("model_path"))
			rec["n"] += 1
			rec["sum"] += rsp
			if rsp > float(rec["max"]):
				rec["max"] = rsp
			var cy: float = (c as Spatial).global_transform.origin.y
			if cy < float(rec["min_y"]):
				rec["min_y"] = cy
			if rsp < 1.0:
				rec["zero"] += 1
				if int(rec["zero"]) == 1:
					rec["zpos"] = Vector2(cy_origin_x(c), cy_origin_z(c))
					rec["zoff"] = curve_offset_of(c)
			_rv_car[cname] = rec
			_rv_samples += 1
			_rv_sum += rsp
			if rsp > _rv_max:
				_rv_max = rsp
			if rsp < 1.0:
				_rv_zero_samples += 1
				_rv_ever_zero[str(c.name)] = true
	if _rivals and _n == _frame:
		var mean: float = _rv_sum / float(max(1, _rv_samples))
		print("[rivals] %s samples %d mean %.1f max %.1f zero_samples %d of %d (%.1f%%) cars_ever_zero %d" % [
			_track.get_file(), _rv_samples, mean, _rv_max, _rv_zero_samples, _rv_samples,
			100.0 * float(_rv_zero_samples) / float(max(1, _rv_samples)), _rv_ever_zero.size()])
		var keys: Array = _rv_car.keys()
		keys.sort()
		for k in keys:
			var r: Dictionary = _rv_car[k]
			print("[rcar] %-14s n %d mean %.1f max %.1f zero %d min_y %.2f  %s  stop_at %s off %.0f" % [str(k), int(r["n"]), float(r["sum"]) / float(max(1, int(r["n"]))), float(r["max"]), int(r["zero"]), float(r["min_y"]), str(r["car"]), str(r.get("zpos", "-")), float(r.get("zoff", -1.0))])

	# harness only: peak capture. Keeps the image of the fastest frame this run actually reached, so the
	# render and the measurement are the same run and the HUD number in the image is the reported one.
	if _peak and _n > _peak_from and _n <= _frame:
		if p != null:
			var spd: float = float(p.get("speed_kmh"))
			if spd > _best_speed:
				_best_speed = spd
				_best_frame = _n
				_best_img = get_viewport().get_texture().get_data()
				_best_img.flip_y()

	# harness only: raise the player car's own top speed. Never hold linear_velocity instead: that breaks
	# ground contact and launches the car off crests.
	if _top > 0.0 and not _top_done and _n >= 3:
		if p != null and p.get("car_data") != null:
			p.get("car_data").top_speed_kmh = _top
			_top_done = true
			print("[view] player top speed raised to %.0f" % _top)

	# harness only: traffic off, with a confirmation line so a switch that did not fire is visible.
	if _traffic_off and not _traffic_done and _n >= 5:
		var rm0: Node = _find_rm(get_tree().get_root())
		if rm0 != null and rm0.get("player_car") != null:
			_kill_traffic(get_tree().get_root(), rm0.get("player_car"))
			_traffic_done = true
			print("[view] traffic off, player car kept")

	# harness only: hold a target speed by writing linear_velocity. Kept for completeness; it breaks
	# ground contact at high speed, so prefer --top for a speed frame.
	if _hold > 0.0 and _n >= _hold_from:
		if _car == null:
			_car = _player()
			if _car == null:
				_car = _find_speed(get_tree().get_root())
				if _car != null:
					print("[hold] WARNING race manager lookup failed, holding a fallback car")
		if _car != null and _car is RigidBody:
			var rb: RigidBody = _car
			var fwd: Vector3 = -rb.global_transform.basis.x
			fwd = -rb.global_transform.basis.z
			rb.linear_velocity = fwd * (_hold / 3.6)
			if _n % 30 == 0:
				print("[hold] frame %d target %.0f actual %.1f km/h" % [_n, _hold, float(_car.get("speed_kmh"))])

	if _n == 8 and _kenney and not _kenney_done:
		_kenney_done = true
		_swap_traffic(self)
	if _n == 2 and OS.get_environment("OVERDRIVE_NOANISO") != "":
		_clear_aniso(self)

	# harness only: save a run of consecutive frames ending at --frame, for a motion clip.
	if _seq > 0 and _n > _frame - _seq and _n <= _frame:
		var simg: Image = get_viewport().get_texture().get_data()
		simg.flip_y()
		simg.save_png("%s_%04d.png" % [_out, _n])
		if _n % 10 == 0:
			print("[seq] frame %d" % _n)
		if _n == _frame:
			get_tree().quit()
	if _n == _frame and _peak:
		if _best_img != null:
			_best_img.save_png(_out)
			print("[peak] saved %s at frame %d, %.1f km/h" % [_out, _best_frame, _best_speed])
		else:
			print("[peak] no frame captured")
		get_tree().quit()
	elif _n == _frame and _seq == 0:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + ".png")
		print("[view] saved " + _out + ".png")
		get_tree().quit()


func _probe_sort(a: Array, b: Array) -> bool:
	return a[0] < b[0]

func _probe_meshes(n: Node, cam: Camera, vs: Vector2, hits: Array) -> void:
	if n is GeometryInstance and (n as GeometryInstance).is_visible_in_tree():
		var mi: GeometryInstance = n
		var box: AABB = mi.get_aabb()
		var gt: Transform = mi.global_transform
		var inside: bool = false
		var mind: float = 1e9
		var minx: float = 1e9
		var maxx: float = -1e9
		var miny: float = 1e9
		var maxy: float = -1e9
		var behind: bool = false
		for i in range(8):
			var c: Vector3 = gt.xform(box.position + Vector3(box.size.x * (i & 1), box.size.y * ((i >> 1) & 1), box.size.z * ((i >> 2) & 1)))
			if cam.is_position_behind(c):
				behind = true
				continue
			var sp: Vector2 = cam.unproject_position(c)
			var sx: float = sp.x / vs.x * 1429.0
			var sy: float = sp.y / vs.y * 804.0
			minx = min(minx, sx)
			maxx = max(maxx, sx)
			miny = min(miny, sy)
			maxy = max(maxy, sy)
			mind = min(mind, cam.global_transform.origin.distance_to(c))
		if maxx > 1270.0 and minx < 1429.0 and maxy > 480.0 and miny < 600.0 and (maxx - minx) < 700.0 and (maxy - miny) < 400.0:
			inside = true
		if inside and mind < 40.0:
			hits.append([mind, "%s [%s]" % [str(mi.get_path()), mi.get_class()], box.size])
	for c in n.get_children():
		_probe_meshes(c, cam, vs, hits)


func _lights_off(n: Node) -> void:
	if n is Light:
		(n as Light).shadow_enabled = false
	for c in n.get_children():
		_lights_off(c)


func _swap_traffic(root: Node) -> void:
	# Dev harness only: put a Kenney Car Kit body on every AI car, scaled to the car it
	# replaces. Specs, physics, wheels and the player's own car are untouched - this exists
	# to answer one question, whether the kit's look sits next to the real cars or fights them.
	var cars: Array = []
	_collect_cars(root, cars)
	var idx: int = 0
	var swapped: int = 0
	for v in cars:
		if bool(v.get("is_player")):
			continue
		var inst: Node = v.get("_model_inst")
		if inst == null:
			continue
		var cd = v.get("car_data")
		var tgt: float = 4.2
		if cd != null and cd.get("body_box_size") != null:
			tgt = float(cd.body_box_size.z)
		var entry: Array = KENNEY_BODIES[idx % KENNEY_BODIES.size()]
		idx += 1
		var ps: PackedScene = load(str(entry[0])) as PackedScene
		if ps == null:
			print("[kenney] missing " + str(entry[0]))
			continue
		var k: Spatial = ps.instance()
		var s: float = tgt / float(entry[1])
		k.scale = Vector3(s, s, s)
		k.translation = Vector3(0.0, 0.3 * s, 0.0)
		inst.visible = false
		var vis: Node = v.get_node_or_null("Visuals")
		if vis != null:
			vis.add_child(k)
			var bb: AABB = _node_aabb(k)
			print("[kenney] %s scale %.2f -> %.2f x %.2f x %.2f (target length %.2f)" % [str(entry[0]).get_file(), s, bb.size.x, bb.size.y, bb.size.z, tgt])
			swapped += 1
	print("[kenney] swapped %d AI cars, player untouched" % swapped)


func _node_aabb(root: Node) -> AABB:
	# harness only: combined AABB of every mesh under a node, in that node's own space
	var out: AABB = AABB()
	var first: bool = true
	var stack: Array = [[root, Transform()]]
	while not stack.empty():
		var pair: Array = stack.pop_back()
		var n: Node = pair[0]
		var xf: Transform = pair[1]
		if n is Spatial:
			xf = xf * (n as Spatial).transform
		if n is MeshInstance and (n as MeshInstance).mesh != null:
			var a: AABB = xf.xform((n as MeshInstance).mesh.get_aabb())
			if first:
				out = a
				first = false
			else:
				out = out.merge(a)
		for c in n.get_children():
			stack.append([c, xf])
	return out
