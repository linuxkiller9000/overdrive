extends Node
# Dev rig (untracked): numbers only, no look judgement. For one track, prints the sky dome's
# painted sun direction next to the DirectionalLight's own direction, and the dome's horizon
# colour next to the fog and ambient colours the world uses.
var _n: int = 0
var _track: String = "res://data/tracks/coastal_sunset_a.tres"
var _race: Node = null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)
	get_viewport().set_update_mode(Viewport.UPDATE_DISABLED)

func _el(d: Vector3) -> float:
	return rad2deg(asin(clamp(d.normalized().y, -1.0, 1.0)))

func _az(d: Vector3) -> float:
	return rad2deg(atan2(d.normalized().x, -d.normalized().z))

func _process(_dt: float) -> void:
	_n += 1
	if _n != 6:
		return
	var track: Node = _race.get("track")
	if track == null:
		print("[Audit] no track"); get_tree().quit(); return
	var sky: MeshInstance = track.get_node_or_null("CircuitSky") as MeshInstance
	var dl: DirectionalLight = track.get_node_or_null("DirectionalLight") as DirectionalLight
	var we: WorldEnvironment = track.get_node_or_null("WorldEnvironment") as WorldEnvironment
	print("[Audit] track=", _track, " scene=", str(track.filename), " look_id=", str(track.get("look").get("id")) if track.get("look") != null else "?")
	if sky == null or not (sky.material_override is ShaderMaterial):
		print("[Audit] no dome"); get_tree().quit(); return
	var m: ShaderMaterial = sky.material_override
	var sd: Vector3 = m.get_shader_param("sun_dir")
	var hor: Color = m.get_shader_param("horizon_color")
	var top: Color = m.get_shader_param("top_color")
	var scol: Color = m.get_shader_param("sun_color")
	var ch: float = m.get_shader_param("cloud_horizon")
	print("[Audit] dome sun_dir=", sd, " el=", "%.1f" % _el(sd), " az=", "%.1f" % _az(sd), " horizon=", hor, " top=", top, " sun_col=", scol, " cloud_horizon=", ch)
	if dl != null:
		var to_sun: Vector3 = dl.transform.basis.z
		print("[Audit] light to_sun=", to_sun, " el=", "%.1f" % _el(to_sun), " az=", "%.1f" % _az(to_sun), " col=", dl.light_color, " energy=", dl.light_energy)
		print("[Audit] dot(dome_sun, light_to_sun)=", "%.4f" % sd.normalized().dot(to_sun.normalized()), " angle_deg=", "%.1f" % rad2deg(acos(clamp(sd.normalized().dot(to_sun.normalized()), -1.0, 1.0))))
		print("[Audit] sun_col vs light_col: ", "rgb diff ", abs(scol.r-dl.light_color.r), " ", abs(scol.g-dl.light_color.g), " ", abs(scol.b-dl.light_color.b))
	if we != null and we.environment != null:
		var e: Environment = we.environment
		print("[Audit] env bg_mode=", e.background_mode, " bg_col=", e.background_color, " ambient=", e.ambient_light_color, " x", e.ambient_light_energy, " fog=", e.fog_enabled, " fog_col=", e.fog_color, " fog ", e.fog_depth_begin, "-", e.fog_depth_end)
		print("[Audit] horizon vs fog: ", "rgb diff ", abs(hor.r-e.fog_color.r), " ", abs(hor.g-e.fog_color.g), " ", abs(hor.b-e.fog_color.b))
		print("[Audit] horizon vs ambient: ", "rgb diff ", abs(hor.r-e.ambient_light_color.r), " ", abs(hor.g-e.ambient_light_color.g), " ", abs(hor.b-e.ambient_light_color.b))
	var rp: Node = track.get_node_or_null("RainParticles")
	if rp != null:
		print("[Audit] rain node=", rp.name, " amount=", rp.amount, " emitting=", rp.emitting, " visible=", rp.visible, " lifetime=", rp.lifetime, " pos=", rp.global_transform.origin, " budget=", Settings.get_particle_budget())
	else:
		print("[Audit] no RainParticles on this track, budget=", Settings.get_particle_budget())
	get_tree().quit()
