extends Node
# Dev probe: runs the real race path, then reports where the car, camera and track
# chunks actually are, and shoots a bird's-eye frame. Never shipped (tools/ is excluded).
var _race: Node = null
var _frame: int = 0
var _done: bool = false

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--event="):
			Game.selected_event_path = "res://data/events/" + a.substr(8) + ".tres"
	if ResourceLoader.exists(Game.selected_event_path):
		var ev0 = load(Game.selected_event_path)
		if ev0 != null and str(ev0.get("track_resource_path")) != "":
			Game.selected_track_path = str(ev0.track_resource_path)
	Settings.assist_mode = true
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)

func _physics_process(_dt: float) -> void:
	_frame += 1
	if _frame != 90 or _done:
		return
	_done = true
	var car: Spatial = _race.get("player_car") as Spatial
	var track: Node = _race.get("track")
	if car != null:
		print("[Probe] car at ", car.global_transform.origin)
		var st: PhysicsDirectSpaceState = car.get_world().direct_space_state
		var hit: Dictionary = st.intersect_ray(car.global_transform.origin + Vector3(0, 50, 0), car.global_transform.origin + Vector3(0, -200, 0), [car], 0xFFFFFFFF)
		if hit.empty():
			print("[Probe] physics ray under car: NOTHING (no floor)")
		else:
			print("[Probe] physics floor under car at y=", hit["position"].y, " collider=", hit["collider"].name)
	if track != null and track.get("racing_path") != null:
		var rp: Path = track.get("racing_path")
		var c: Curve3D = rp.curve
		var p0: Vector3 = rp.global_transform.xform(c.interpolate_baked(0.0))
		print("[Probe] track start (racing_path 0) ", p0)
		if car != null:
			var co: Vector3 = car.global_transform.origin
			print("[Probe] spawn-to-start dist ", co.distance_to(p0), " horizontal ", Vector2(co.x - p0.x, co.z - p0.z).length(), " car_y minus road_y ", co.y - p0.y)
	if track != null:
		var sp: PhysicsDirectSpaceState = (track as Spatial).get_world().direct_space_state
		for x in [903.0, 920.0, 1000.0, 1100.0]:
			var h2: Dictionary = sp.intersect_ray(Vector3(x, 60, -569.2), Vector3(x, -100, -569.2), [], 0xFFFFFFFF)
			print("[Probe] ray at x=", x, " -> ", "none" if h2.empty() else str(h2["position"].y))
		var tcb: Node = track.get_node_or_null("TrackCollision")
		if tcb != null:
			for ch2 in tcb.get_children():
				if ch2 is CollisionShape:
					print("[Probe] shape child ", ch2.name, " faces ", (ch2.shape as ConcavePolygonShape).get_faces().size() / 3)
					var fcs: PoolVector3Array = (ch2.shape as ConcavePolygonShape).get_faces()
					var nan_c: int = 0
					var hits: int = 0
					var tried: int = 0
					var k: int = 0
					while k + 2 < fcs.size() and tried < 40:
						var cen: Vector3 = (fcs[k] + fcs[k + 1] + fcs[k + 2]) / 3.0
						var hh: Dictionary = sp.intersect_ray(cen + Vector3(0, 5, 0), cen - Vector3(0, 5, 0), [], 0xFFFFFFFF)
						tried += 1
						if not hh.empty():
							hits += 1
						k += 3 * 130
					print("[Probe] centroid rays hit ", hits, "/", tried, " body ", (tcb as Spatial).global_transform.origin, " layer ", (tcb as CollisionObject).collision_layer)
	var cam: Camera = get_viewport().get_camera()
	if cam != null:
		print("[Probe] live camera ", cam.name, " at ", cam.global_transform.origin, " far=", cam.far, " fov=", cam.fov, " mask=", cam.cull_mask)
	else:
		print("[Probe] NO LIVE CAMERA")
	if track != null:
		var shown: int = 0
		var total: int = 0
		for ch in track.get_children():
			if ch is MeshInstance:
				total += 1
				if ch.visible:
					shown += 1
				if total <= 3:
					print("[Probe] chunk ", ch.name, " visible=", ch.visible, " aabb=", ch.global_transform.xform(ch.get_aabb()))
		print("[Probe] track mesh children visible: ", shown, "/", total)
	# UI forensics: find every visible Control and its rect
	var ctrls: Array = []
	_collect_ctrls(get_tree().root, ctrls)
	for c in ctrls:
		var r: Rect2 = (c as Control).get_global_rect()
		if r.size.x > 0 and r.size.y > 0:
			print("[ProbeUI] ", c.get_path(), " rect=", r, " modulate=", (c as Control).modulate)
	# environment + dome forensics
	for n in get_tree().get_nodes_in_group("track_look"):
		print("[Probe] track_look node: ", n.name, " look.sky_top=", n.get("look").sky_top if n.get("look") != null else "null")
	var wes: Array = []
	_collect_we(get_tree().root, wes)
	for we in wes:
		var e: Environment = (we as WorldEnvironment).environment
		if e != null:
			print("[Probe] WorldEnvironment '", we.name, "' bg_mode=", e.background_mode, " bg_col=", e.background_color, " fog=", e.fog_enabled, " fog_col=", e.fog_color, " fog ", e.fog_depth_begin, "-", e.fog_depth_end, " ambient=", e.ambient_light_color, " x", e.ambient_light_energy)
	var cam2: Camera = get_viewport().get_camera()
	if cam2 != null:
		var sd: MeshInstance = cam2.get_node_or_null("SkyDome") as MeshInstance
		if sd != null:
			var m: ShaderMaterial = sd.material_override as ShaderMaterial
			print("[Probe] SkyDome visible=", sd.visible, " top=", m.get_shader_param("top_color"), " horizon=", m.get_shader_param("horizon_color"), " ground=", m.get_shader_param("ground_color"))
		else:
			print("[Probe] no SkyDome under camera")
	var cs: MeshInstance = track.get_node_or_null("CircuitSky") as MeshInstance
	if cs != null:
		print("[Probe] CircuitSky visible=", cs.visible)
	else:
		print("[Probe] no CircuitSky in track")
	# collision forensics
	var tc: StaticBody = track.get_node_or_null("TrackCollision") as StaticBody
	if tc == null:
		print("[Probe] NO TrackCollision node")
	else:
		var sh: CollisionShape = tc.get_node_or_null("CollisionShape") as CollisionShape
		var faces: PoolVector3Array = (sh.shape as ConcavePolygonShape).get_faces() if sh != null and sh.shape != null else PoolVector3Array()
		print("[Probe] TrackCollision layer=", tc.collision_layer, " faces_verts=", faces.size(), " %3=", faces.size() % 3)
		if faces.size() >= 3:
			var mn: Vector3 = faces[0]
			var mx: Vector3 = faces[0]
			for v in faces:
				mn = Vector3(min(mn.x, v.x), min(mn.y, v.y), min(mn.z, v.z))
				mx = Vector3(max(mx.x, v.x), max(mx.y, v.y), max(mx.z, v.z))
			print("[Probe] collider span x ", mn.x, "..", mx.x, " y ", mn.y, "..", mx.y, " z ", mn.z, "..", mx.z)
	# bird's-eye over the car
	if car != null:
		var bc: Camera = Camera.new()
		bc.far = 3000.0
		add_child(bc)
		bc.global_transform = Transform(Basis(Vector3(1, 0, 0), deg2rad(-90.0)), car.global_transform.origin + Vector3(0, 300, 0))
		bc.current = true
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/downloads/probe_bird.png")
		# chase-level view, 12 m behind and 5 m above the car, looking at it
		var fwd: Vector3 = -car.global_transform.basis.z.normalized()
		bc.global_transform = Transform(Basis(), car.global_transform.origin - fwd * 12.0 + Vector3(0, 5, 0))
		bc.look_at(car.global_transform.origin, Vector3.UP)
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		var img2: Image = get_viewport().get_texture().get_data()
		img2.flip_y()
		img2.save_png("/downloads/probe_chase.png")
	get_tree().quit(0)

func _collect_we(n: Node, out: Array) -> void:
	if n is WorldEnvironment:
		out.append(n)
	for c in n.get_children():
		_collect_we(c, out)

func _collect_ctrls(n: Node, out: Array) -> void:
	if n is Control and n.visible:
		out.append(n)
	for c in n.get_children():
		_collect_ctrls(c, out)
