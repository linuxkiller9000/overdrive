extends Node
# Dev rig (untracked, harness only). Real chase view of one track, plus per-frame render
# cost at the capture frame, plus a sun-facing scan.
# --frame=N capture frame, --out=/tmp/x, --skip=1 disables drawing until 5 frames before
# the capture (fast-forward through the AI drive), --scan=1 prints the angle between the
# camera forward and the sky dome's sun direction every 30 frames.
var _n: int = 0
var _track: String = "res://data/tracks/coastal_sunset_a.tres"
var _out: String = "/tmp/stat_view"
var _frame: int = 240
var _skip: bool = false
var _scan: bool = false
var _aim: bool = false
var _fogtest: bool = false
var _norain: bool = false
var _race: Node = null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		if a.begins_with("--out="):
			_out = a.substr(6)
		if a.begins_with("--skip="):
			_skip = true
		if a.begins_with("--scan="):
			_scan = true
		if a.begins_with("--aim="):
			_aim = true
		if a.begins_with("--fogtest="):
			_fogtest = true
		if a.begins_with("--norain="):
			_norain = true
	var td = load(_track)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)
	if _skip:
		get_viewport().set_update_mode(Viewport.UPDATE_DISABLED)

func _clear_aniso(n: Node) -> void:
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

func _sun_dir() -> Vector3:
	var track: Node = _race.get("track") if _race != null else null
	if track == null:
		return Vector3.ZERO
	var sky: MeshInstance = track.get_node_or_null("CircuitSky") as MeshInstance
	if sky == null or not (sky.material_override is ShaderMaterial):
		return Vector3.ZERO
	return (sky.material_override as ShaderMaterial).get_shader_param("sun_dir")

func _process(_d: float) -> void:
	_n += 1
	if _n == 2 and OS.get_environment("OVERDRIVE_NOANISO") != "":
		_clear_aniso(self)
	if _skip and _n == _frame - 5:
		get_viewport().set_update_mode(Viewport.UPDATE_ALWAYS)
	if _scan and _n % 30 == 0:
		var cam: Camera = get_viewport().get_camera()
		if cam != null:
			var fwd: Vector3 = -cam.global_transform.basis.z.normalized()
			var sd: Vector3 = _sun_dir()
			print("[Sun] frame=", _n, " dot=", "%.3f" % fwd.dot(sd.normalized() if sd.length() > 0.01 else sd),
				" sun_dir=", sd, " cam=", cam.global_transform.origin)
	if _norain and _n == 5:
		var tr2: Node = _race.get("track")
		var rp: Node = tr2.get_node_or_null("RainParticles")
		if rp != null:
			rp.visible = false
			print("[NoRain] hid RainParticles, amount=", rp.amount)
	if _fogtest and _n == 5:
		var tr: Node = _race.get("track")
		var we: WorldEnvironment = tr.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null and we.environment != null:
			var e: Environment = we.environment.duplicate()
			e.fog_color = Color(1.0, 0.0, 1.0)
			e.fog_enabled = true
			we.environment = e
			print("[FogTest] fog_color set to magenta, fog_enabled=", e.fog_enabled, " range ", e.fog_depth_begin, "-", e.fog_depth_end)
	if _aim and _n == _frame - 2:
		# the race camera itself, same position, same fov, aimed at the sun: what the player
		# sees when the road points that way. Only the aim differs, nothing else.
		var c: Camera = get_viewport().get_camera()
		var sd: Vector3 = _sun_dir()
		if c != null and sd.length() > 0.01:
			c.set_physics_process(false)
			c.look_at(c.global_transform.origin + sd.normalized() * 100.0, Vector3.UP)
			print("[Aim] camera aimed at sun, dot now ", "%.3f" % (-c.global_transform.basis.z.normalized()).dot(sd.normalized()))
	if _n >= _frame - 3 and _n <= _frame:
		print("[Stat] frame=", _n,
			" draw_calls=", int(Performance.get_monitor(Performance.RENDER_DRAW_CALLS_IN_FRAME)),
			" verts=", int(Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME)),
			" objects=", int(Performance.get_monitor(Performance.RENDER_OBJECTS_IN_FRAME)),
			" mat_changes=", int(Performance.get_monitor(Performance.RENDER_MATERIAL_CHANGES_IN_FRAME)))
	if _n == _frame:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + ".png")
		print("[Stat] saved " + _out + ".png")
		get_tree().quit()
