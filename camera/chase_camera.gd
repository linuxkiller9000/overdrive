class_name ChaseCamera
extends Camera

export(NodePath) var target_path: NodePath
export(float) var base_fov: float = 70.0
export(float) var max_fov: float = 92.0
export(float) var follow_distance: float = 6.2
export(float) var follow_height: float = 2.15

var target: ArcadeVehicle = null
var shake_trauma: float = 0.0
var _hit_stop_timer: float = 0.0
var _prev_nitro: int = 0
var _speed_lines: SpeedLines = null

func _ready() -> void:
	if target_path != NodePath(""):
		target = get_node_or_null(target_path) as ArcadeVehicle
	Events.connect("takedown", self, "_on_takedown")
	_setup_sky()
	if Settings.get_particle_budget() > 0:
		_speed_lines = SpeedLines.new()
		_speed_lines.translation = Vector3(0.0, 0.0, -10.0)
		add_child(_speed_lines)

func _setup_sky() -> void:
	# GLES2 has no Sky resource, so the gradient lives on a dome parented to the camera.
	if not ResourceLoader.exists("res://shaders/sky_gradient_gles2.shader"):
		return
	var dome: MeshInstance = MeshInstance.new()
	dome.name = "SkyDome"
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 480.0
	sphere.height = 960.0
	sphere.radial_segments = 24
	sphere.rings = 12
	dome.mesh = sphere
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://shaders/sky_gradient_gles2.shader")
	dome.material_override = mat
	add_child(dome)
	_refresh_sky()
	call_deferred("_refresh_sky")

func _refresh_sky() -> void:
	var dome: MeshInstance = get_node_or_null("SkyDome") as MeshInstance
	if dome == null or not (dome.material_override is ShaderMaterial):
		return
	var nodes: Array = get_tree().get_nodes_in_group("track_look")
	if nodes.empty():
		return
	var lk = nodes[0].get("look")
	if lk == null:
		return
	var mat: ShaderMaterial = dome.material_override as ShaderMaterial
	mat.set_shader_param("top_color", lk.sky_top)
	mat.set_shader_param("horizon_color", lk.sky_horizon)
	mat.set_shader_param("ground_color", lk.sky_ground)

func add_shake(amount: float) -> void:
	if Settings.camera_shake:
		shake_trauma = clamp(shake_trauma + amount, 0.0, 1.0)

func trigger_hit_stop(duration: float = 0.06) -> void:
	_hit_stop_timer = duration
	Engine.time_scale = 0.15

func _on_takedown(attacker, _victim) -> void:
	if attacker == target:
		add_shake(0.85)
		trigger_hit_stop(0.05)

func _physics_process(delta: float) -> void:
	if _hit_stop_timer > 0.0:
		_hit_stop_timer -= delta / max(0.05, Engine.time_scale)
		if _hit_stop_timer <= 0.0:
			Engine.time_scale = 1.0

	if target == null or not is_instance_valid(target):
		return

	var back: Vector3 = target.global_transform.basis.z
	var right: Vector3 = target.global_transform.basis.x
	var drift_offset: float = target.drift.drift_angle * 1.4
	var desired_pos: Vector3 = target.global_transform.origin + back * follow_distance + Vector3.UP * follow_height + right * drift_offset

	global_transform.origin = global_transform.origin.linear_interpolate(desired_pos, clamp(delta * 9.5, 0.0, 1.0))
	var look_pt: Vector3 = target.global_transform.origin - back * 4.0 + Vector3.UP * 0.9
	look_at(look_pt, Vector3.UP)

	if target.nitro.state != NitroSystem.State.IDLE and _prev_nitro == NitroSystem.State.IDLE:
		fov += 10.0
	_prev_nitro = target.nitro.state
	var speed_ratio: float = clamp(target.speed_kmh / max(1.0, target.car_data.top_speed_kmh), 0.0, 1.3)
	var nitro_kick: float = 8.0 if target.nitro.state != NitroSystem.State.IDLE else 0.0
	fov = lerp(fov, clamp(lerp(base_fov, max_fov, speed_ratio) + nitro_kick, 68.0, 110.0), clamp(delta * 6.0, 0.0, 1.0))
	if _speed_lines != null and is_instance_valid(_speed_lines):
		_speed_lines.set_active(target.speed_kmh > 0.7 * target.car_data.top_speed_kmh)

	if shake_trauma > 0.001:
		var s: float = shake_trauma * shake_trauma * 0.35
		h_offset = rand_range(-s, s)
		v_offset = rand_range(-s, s)
		shake_trauma = max(0.0, shake_trauma - delta * 2.2)
	else:
		h_offset = 0.0
		v_offset = 0.0
