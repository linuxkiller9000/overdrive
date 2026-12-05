class_name ArcadeVehicle
extends RigidBody
const Tuning = preload("res://vehicle/tuning.gd")
const CustomParts = preload("res://vehicle/custom_parts.gd")

export(Resource) var car_data
export(bool) var is_player: bool = true
export(String) var racer_name: String = "Player"

var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0
var handbrake_input: bool = false
var brake_just_pressed: bool = false

var speed_kmh: float = 0.0
var simulated_gear: int = 1
var rpm_norm: float = 0.15
var is_wrecked: bool = false
var controls_enabled: bool = true
var race_progress: float = 0.0
var current_lap: int = 1
var stunts_count: int = 0
var takedowns_count: int = 0
var _wreck_timer: float = 0.0
var _last_safe_transform: Transform = Transform.IDENTITY
var road_curve: Curve3D = null   # set by the race manager; used to find a clear respawn point
var _crash_cd: float = 0.0
var _safe_check_t: float = 0.0
const ROAD_HALF_WIDTH: float = 8.0

var wheels: Array = []
var nitro: NitroSystem
var inventory: PowerUpInventory
var _body_meshes: Array = []
var _dmg_mat: ShaderMaterial = null
var _dmg_shown: int = 0
var _prev_lv: Vector3 = Vector3.ZERO
var _grace: float = 2.0
var _destroyed: bool = false
var eliminated: bool = false
var _wreck_xf: Transform = Transform.IDENTITY
var _base_lin_damp: float = 0.08
var _base_ang_damp: float = 0.45
var _smoke: CPUParticles = null
const DESTROY_TIME: float = 5.0
const DMG_SHADER: Shader = preload("res://shaders/car_damage.shader")
const CarPainter = preload("res://vehicle/car_painter.gd")
var drift: DriftController
var stunt_detector: StuntDetector
var fx: VehicleFX
var v_audio: VehicleAudio
# Per-seat input. Godot actions are global, so each seat reads its own action names:
# seat one is "" (accelerate, brake, ...), seat two is "p2_" (p2_accelerate, p2_brake, ...).
const FALL_RESET_M: float = 25.0
var input_prefix: String = ""
var paint_material: ShaderMaterial
var _paint_mats: Array = []      # per-surface tint materials on the real model
var _paint_color: Color = Color("#D4AF37")
var _debug_label: Label = null
var _has_model: bool = false
var _model_inst: Spatial = null
var _model_path_used: String = ""
var _blob: MeshInstance = null
var _blob_ray: RayCast = null


func _ready() -> void:
	if car_data == null:
		car_data = load("res://data/cars/vortex_rs.tres")
	# Tuned parts are the player's own build: apply them to a private copy so the
	# shared .tres is never changed and AI cars keep the stock numbers.
	if is_player:
		car_data = Tuning.apply(car_data, str(car_data.id))
	mass = car_data.mass_kg
	contact_monitor = true
	can_sleep = false   # a respawned car that falls asleep above the road never gets suspension forces again (the lap-249 wedge)
	contacts_reported = 4
	connect("body_entered", self, "_on_body_entered")

	nitro = NitroSystem.new()
	nitro.configure(car_data)
	nitro.owner_car = self
	nitro.connect("gained", self, "_on_nitro_gained")
	add_child(nitro)
	inventory = PowerUpInventory.new()
	inventory.max_health = float(car_data.get("max_hull"))
	inventory.health = inventory.max_health
	add_child(inventory)
	_base_lin_damp = linear_damp
	_base_ang_damp = angular_damp

	drift = DriftController.new()
	add_child(drift)

	stunt_detector = StuntDetector.new()
	add_child(stunt_detector)

	fx = VehicleFX.new()
	add_child(fx)

	v_audio = VehicleAudio.new()
	# Own car: 2D audio, always at the listener. Other cars: 3D, panned.
	v_audio.player_owned = is_player
	add_child(v_audio)
	add_to_group("vehicles")
	# Engine character follows the car: a 330 km/h hypercar revs higher than a
	# 200 km/h hatch, so the same four loops read as different machines.
	var top_kmh: float = float(car_data.get("top_speed_kmh")) if car_data != null else 240.0
	v_audio.pitch_bias = clamp(0.92 + (top_kmh - 200.0) / 900.0, 0.92, 1.12)

	for child in get_children():
		if child is ArcadeWheel:
			wheels.append(child)

	_setup_paint_material()
	_apply_model()
	_setup_lights()
	_setup_wheels()
	_setup_blob_shadow()
	_last_safe_transform = global_transform

	if is_player:
		_debug_label = Label.new()
		_debug_label.visible = false
		_debug_label.rect_position = Vector2(24, 140)
		var cl: CanvasLayer = CanvasLayer.new()
		cl.layer = 50
		cl.add_child(_debug_label)
		add_child(cl)

func _apply_model() -> void:
	var mp: String = str(car_data.get("model_path"))
	var hp: String = str(car_data.get("model_path_hi"))
	if is_player and hp != "" and ResourceLoader.exists(hp):
		mp = hp
	if mp == "" or not ResourceLoader.exists(mp):
		return
	_model_path_used = mp
	print("[Car] ", racer_name, " model ", mp)
	var ps: PackedScene = load(mp) as PackedScene
	if ps == null:
		return
	var vis: Node = get_node_or_null("Visuals")
	var body: Node = get_node_or_null("Visuals/BodyLOD0")
	if vis == null:
		return
	if body != null:
		(body as MeshInstance).mesh = null
	_has_model = true
	var inst: Spatial = ps.instance()
	var sc: float = float(car_data.get("model_scale"))
	inst.scale = Vector3(sc, sc, sc)
	# the wheel raycast origins sit 0.42 above the tyre contact line at rest, body origin is at the car centre
	inst.translation = Vector3(0.0, float(car_data.get("model_y")), 0.0)
	vis.add_child(inst)
	_model_inst = inst
	if is_player:
		# Body kit and underglow the player bought in the garage follow the car onto the grid.
		CustomParts.apply(_model_inst, car_data, Progression.get_car_customization(str(car_data.id)))
	_collect_meshes(inst)
	_apply_paint_to_model()
	_apply_fit()
	for w in wheels:
		var mi: Spatial = w.get_node_or_null("Mesh") as Spatial
		if mi != null:
			mi.visible = false

func _collect_meshes(n: Node) -> void:
	if n is MeshInstance:
		_body_meshes.append(n)
	for c in n.get_children():
		_collect_meshes(c)

# Damage look: a shared scorch/soot overlay (material_overlay) on every body mesh, driven by missing hull.
func update_damage_visual() -> void:
	if inventory == null:
		return
	var dmg: float = 1.0 if _destroyed else clamp(1.0 - inventory.health / max(1.0, inventory.max_health), 0.0, 1.0)
	if _body_meshes.empty():
		return
	var step: int = int(round(dmg * 20.0))
	if step == _dmg_shown:
		return
	_dmg_shown = step
	if step == 0:
		for m in _body_meshes:
			m.material_overlay = null
		return
	if _dmg_mat == null:
		_dmg_mat = ShaderMaterial.new()
		_dmg_mat.shader = DMG_SHADER
	_dmg_mat.set_shader_param("damage", dmg)
	for m in _body_meshes:
		m.material_overlay = _dmg_mat

func hurt(amount: float, attacker = null) -> void:
	if inventory == null or is_wrecked or amount <= 0.0:
		return
	if inventory.has_shield():
		_shield_absorb_cue()
		return
	if inventory.apply_damage(amount):
		trigger_wreck(attacker)
	update_damage_visual()

var _shield_fx_cd: float = 0.0
func _shield_absorb_cue() -> void:
	if _shield_fx_cd > 0.0:
		return
	_shield_fx_cd = 0.18
	fx.shield_absorb()
	v_audio.play_oneshot("res://audio/sfx/shield_absorb.wav")

func _shield_break_cue() -> void:
	fx.shield_break()
	v_audio.play_oneshot("res://audio/sfx/shield_break.wav")

# Hard impacts: a sudden horizontal speed change in one physics tick is a crash (walls, other cars).
func _collision_damage(delta: float) -> void:
	var lv: Vector3 = linear_velocity
	if _grace > 0.0:
		_grace -= delta
	else:
		var dv: Vector3 = lv - _prev_lv
		dv.y = 0.0
		var d: float = dv.length()
		_crash_cd = max(0.0, _crash_cd - delta)
		# one impact = one hit: a scrape along a wall at speed must not chain-kill tick after tick
		if d > 3.0 and _crash_cd <= 0.0:
			hurt(min((d - 3.0) * 2.0, 25.0))
			_crash_cd = 0.4
	_prev_lv = lv

func _apply_fit() -> void:
	var xf: float = float(car_data.get("wheel_x_f"))
	if xf <= 0.0:
		return
	var xr: float = float(car_data.get("wheel_x_r"))
	var zf: float = float(car_data.get("wheel_z_f"))
	var zr: float = float(car_data.get("wheel_z_r"))
	for w in wheels:
		var t: Vector3 = w.translation
		var left: bool = t.x < 0.0
		var front: bool = t.z < 0.0
		w.translation = Vector3((-1.0 if left else 1.0) * (xf if front else xr), t.y, zf if front else zr)
	var bs: Vector3 = car_data.get("body_box_size")
	var cs: CollisionShape = get_node_or_null("CollisionShape") as CollisionShape
	if cs != null and bs.x > 0.0:
		var box: BoxShape = BoxShape.new()
		box.extents = bs * 0.5
		cs.shape = box
		cs.translation = Vector3(0.0, float(car_data.get("body_box_y")), 0.0)

func _setup_paint_material() -> void:
	paint_material = ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/car_paint_gles2.shader"):
		paint_material.shader = load("res://shaders/car_paint_gles2.shader")
	var col_hex: String = str(Save.data.get("car_paint", "#D4AF37")) if is_player else "#D42A1E"
	_paint_color = Color(col_hex)
	paint_material.set_shader_param("base_color", _paint_color)
	var body_mesh: MeshInstance = get_node_or_null("Visuals/BodyLOD0") as MeshInstance
	if body_mesh != null:
		body_mesh.material_override = paint_material

var _tail_mat: SpatialMaterial

func _setup_lights() -> void:
	if _has_model:
		return
	# Emissive lamps: cheap, unshaded, and they read at 150 km/h at night.
	var housing_mat: SpatialMaterial = SpatialMaterial.new()
	housing_mat.albedo_color = Color("#0B0E16")
	housing_mat.roughness = 0.85
	var head_mat: SpatialMaterial = SpatialMaterial.new()
	head_mat.flags_unshaded = true
	head_mat.albedo_color = Color("#CFEFFF")
	head_mat.emission_enabled = true
	head_mat.emission = Color("#9BE7FF")
	head_mat.emission_energy = 2.4
	for sx in [-0.54, 0.54]:
		var housing: MeshInstance = MeshInstance.new()
		var hmesh: CubeMesh = CubeMesh.new()
		hmesh.size = Vector3(0.46, 0.19, 0.12)
		hmesh.material = housing_mat
		housing.mesh = hmesh
		housing.translation = Vector3(sx, 0.74, -2.22)
		add_child(housing)

		var lamp: MeshInstance = MeshInstance.new()
		var lmesh: CubeMesh = CubeMesh.new()
		lmesh.size = Vector3(0.36, 0.13, 0.10)
		lmesh.material = head_mat
		lamp.mesh = lmesh
		lamp.translation = Vector3(sx, 0.74, -2.26)
		add_child(lamp)

	_tail_mat = SpatialMaterial.new()
	_tail_mat.flags_unshaded = true
	_tail_mat.albedo_color = Color("#FF2E88")
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color("#FF2E88")
	_tail_mat.emission_energy = 1.2
	var bar: MeshInstance = MeshInstance.new()
	var bmesh: CubeMesh = CubeMesh.new()
	bmesh.size = Vector3(1.30, 0.10, 0.08)
	bmesh.material = _tail_mat
	bar.mesh = bmesh
	bar.translation = Vector3(0.0, 0.80, 2.31)
	add_child(bar)

	var tail_glow_mat: ShaderMaterial = ShaderMaterial.new()
	tail_glow_mat.shader = load("res://shaders/glow_soft_gles2.shader")
	var tail_glow: MeshInstance = MeshInstance.new()
	var tgmesh: PlaneMesh = PlaneMesh.new()
	tgmesh.size = Vector2(2.4, 3.0)
	tgmesh.material = tail_glow_mat
	tail_glow.mesh = tgmesh
	tail_glow.translation = Vector3(0.0, 0.03, 3.4)
	add_child(tail_glow)

func _setup_wheels() -> void:
	# Dark rubber tyres instead of untextured white cylinders.
	var tyre: SpatialMaterial = SpatialMaterial.new()
	tyre.albedo_color = Color("#0B0E16")
	tyre.roughness = 0.95
	tyre.metallic = 0.0
	for w in wheels:
		var mi: MeshInstance = w.get_node_or_null("Mesh") as MeshInstance
		if mi != null:
			mi.material_override = tyre
	_apply_body_liner_materials()

func _apply_body_liner_materials() -> void:
	var body_mesh: MeshInstance = get_node_or_null("Visuals/BodyLOD0") as MeshInstance
	if body_mesh == null or body_mesh.mesh == null:
		return
	var surf_count: int = body_mesh.mesh.get_surface_count()
	if surf_count <= 0:
		return
	var dark_mat: SpatialMaterial = SpatialMaterial.new()
	dark_mat.flags_unshaded = true
	dark_mat.albedo_color = Color(0.03, 0.03, 0.05)
	var base_mat: Material = body_mesh.material_override
	if base_mat != null:
		body_mesh.material_override = null
	for idx in range(surf_count):
		var sname: String = body_mesh.mesh.surface_get_name(idx).to_lower()
		if sname.find("liner") != -1 or sname.find("trim") != -1 or (sname == "" and idx >= 3):
			body_mesh.set_surface_material(idx, dark_mat)
		elif base_mat != null:
			body_mesh.set_surface_material(idx, base_mat)

# The chosen colour has to reach the car that is actually on the grid. BodyLOD0 is the
# placeholder mesh and its mesh is cleared as soon as the real model loads, so the paint
# shader on it never shows; the model's own surfaces get a tint material here instead.
func _apply_paint_to_model() -> void:
	if not _has_model:
		return
	# Paint like a real car: only the surfaces the paint map marks as body paint take the
	# palette colour; glass, wheels, trim, lights and interior keep their own material.
	var car_id: String = _model_path_used.get_file().get_basename()
	_paint_mats = CarPainter.apply(_body_meshes, car_id, _adjusted_paint(), 1.0, 0.20, 0.34, _model_inst)

func is_player_seat_two() -> bool:
	return input_prefix != ""

# Per-look paint recipe from the track TrackLook (night looks push the self-lit term and
# pre-compensate the paint colour against the grade).
var _paint_sat: float = 1.0
var _paint_val: float = 1.0
var _paint_hue: float = 0.0

func set_paint_recipe(emission_scale: float, metallic: float, saturation: float = 1.0, value: float = 1.0, hue_shift: float = 0.0) -> void:
	_paint_sat = saturation
	_paint_val = value
	_paint_hue = hue_shift
	for sm in _paint_mats:
		if sm != null and is_instance_valid(sm):
			sm.set_shader_param("emission_scale", emission_scale)
			sm.set_shader_param("paint_metallic", metallic)
	_apply_paint_color()

func _adjusted_paint() -> Color:
	# The hue pre-compensation is calibrated for the gold/orange band (the night LUT rotates
	# yellows ~+17 deg); applying it to reds or blues pushes them magenta/cyan, so it fades
	# to zero outside the warm band.
	var hd: float = _paint_color.h * 360.0
	var w: float = clamp(1.0 - max(0.0, abs(hd - 46.0) - 24.0) / 20.0, 0.0, 1.0)
	return Color.from_hsv(fposmod(hd + _paint_hue * w, 360.0) / 360.0, clamp(_paint_color.s * _paint_sat, 0.0, 1.0), clamp(_paint_color.v * _paint_val, 0.0, 1.0))

func _apply_paint_color() -> void:
	var col: Color = _adjusted_paint()
	if paint_material != null:
		paint_material.set_shader_param("base_color", col)
	for sm in _paint_mats:
		if sm != null and is_instance_valid(sm):
			sm.set_shader_param("base_color", col)

func set_paint_color(col: Color) -> void:
	_paint_color = col
	_apply_paint_color()

func _unhandled_input(event: InputEvent) -> void:
	if not is_player:
		return
	if event is InputEventKey and event.pressed and event.scancode == KEY_F3 and _debug_label != null:
		_debug_label.visible = not _debug_label.visible
	if controls_enabled and event.is_action_pressed("fire"):
		fire_active_powerup(true)
	elif controls_enabled and event.is_action_pressed("fire_back"):
		fire_active_powerup(false)
	elif controls_enabled and event.is_action_pressed("cycle_powerup") and inventory != null:
		inventory.cycle_slot()
	if controls_enabled and event.is_action_pressed("nitro"):
		var prev_state: int = nitro.state
		var next_state: int = nitro.on_nitro_pressed()
		if next_state != prev_state:
			Events.emit_signal("nitro_state_changed", self, next_state)
			if next_state == NitroSystem.State.SHOCKWAVE:
				v_audio.play_oneshot("res://audio/sfx/nitro_shockwave.wav")
				v_audio.play_oneshot("res://audio/engines/turbo_whine.wav")
			elif next_state != NitroSystem.State.IDLE:
				v_audio.play_oneshot("res://audio/sfx/nitro_boost.wav")
			elif prev_state != NitroSystem.State.IDLE:
				v_audio.play_oneshot("res://audio/engines/backfire.wav")

# Soft blob under the car: the 130 m sun shadow map resolves to ~5 cm texels at the car,
# which stair-steps the contact shadow. A small unshaded gradient quad laid on the road
# hides the stepping where the eye looks, for one raycast plus one transparent quad per car.
func _setup_blob_shadow() -> void:
	_blob_ray = RayCast.new()
	_blob_ray.cast_to = Vector3(0.0, -4.0, 0.0)
	_blob_ray.enabled = true
	add_child(_blob_ray)
	var img: Image = Image.new()
	img.create(64, 64, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(64):
		for x in range(64):
			var d: float = Vector2(float(x) - 31.5, float(y) - 31.5).length() / 31.5
			var a: float = clamp(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a * a))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img, 0)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.35)
	mat.albedo_texture = tex
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(2.1, 4.3)
	_blob = MeshInstance.new()
	_blob.mesh = q
	_blob.material_override = mat
	_blob.cast_shadow = MeshInstance.SHADOW_CASTING_SETTING_OFF
	add_child(_blob)

func _update_blob_shadow() -> void:
	if _blob == null or _blob_ray == null:
		return
	_blob_ray.force_raycast_update()
	if _blob_ray.is_colliding():
		_blob.visible = true
		var p: Vector3 = _blob_ray.get_collision_point() + Vector3(0.0, 0.05, 0.0)
		_blob.global_transform = Transform(Basis(Vector3(1.0, 0.0, 0.0), -PI * 0.5), p)
	else:
		_blob.visible = false

func _physics_process(delta: float) -> void:
	_update_blob_shadow()
	if is_wrecked:
		_wreck_timer -= delta
		if _wreck_timer <= 0.0:
			if _destroyed:
				_after_destroyed()
			else:
				respawn_at(_last_safe_transform)
		return

	# Braga, Dijon and Fuente Alamo have no ground (and mostly no wall) past the road edge, so a car that
	# leaves the road falls for ever. Put it back on its last pose that was on the road.
	if _last_safe_transform.origin != Vector3.ZERO and global_transform.origin.y < _last_safe_transform.origin.y - FALL_RESET_M:
		respawn_at(_last_safe_transform)
		return
	if is_player:
		_read_player_inputs()
	_collision_damage(delta)

	var fwd: Vector3 = -global_transform.basis.z
	var right: Vector3 = global_transform.basis.x
	var fwd_speed: float = linear_velocity.dot(fwd)
	speed_kmh = abs(fwd_speed) * 3.6
	var speed_ratio: float = clamp(speed_kmh / max(1.0, car_data.top_speed_kmh), 0.0, 1.4)

	# 4-Raycast Suspension & Ground check
	var grounded_count: int = 0
	var max_steer_rad: float = deg2rad(car_data.max_steer_deg) * lerp(1.0, 0.42, clamp(speed_ratio, 0.0, 1.0))
	var steer_rad: float = steer_input * max_steer_rad

	for w in wheels:
		var susp_force: Vector3 = w.compute_suspension(self, car_data, delta)
		if w.is_grounded:
			grounded_count += 1
			add_force(susp_force, w.global_transform.origin - global_transform.origin)
		w.update_wheel_visual(car_data.suspension_rest_length, steer_rad, -fwd_speed * delta / 0.36)

	var is_grounded: bool = grounded_count >= 2
	_safe_check_t -= delta
	if is_grounded and global_transform.basis.y.y > 0.7 and _safe_check_t <= 0.0:
		_safe_check_t = 0.25
		if _on_road(global_transform.origin):
			_last_safe_transform = global_transform

	# Drift & Nitro
	var slip_signed: float = atan2(linear_velocity.dot(right), max(fwd_speed, 1.0))
	# Sliding hard counts for smoke, screech and skid marks even when it is not a scored
	# drift: a fast corner already pushes the tyres past their grip.
	var is_sliding: bool = is_grounded and speed_kmh > 32.0 and abs(slip_signed) > 0.16
	var drift_nitro: float = drift.update_drift(delta, speed_kmh, steer_input, handbrake_input, brake_just_pressed, is_grounded, slip_signed, throttle_input)
	nitro.add_nitro(drift_nitro)
	var _had_shield: bool = inventory.has_shield()
	inventory.step(delta)
	if _had_shield and not inventory.has_shield():
		_shield_break_cue()
	_shield_fx_cd = max(0.0, _shield_fx_cd - delta)
	var nitro_mult: float = nitro.step(delta, car_data)
	if nitro.shock_pending:
		nitro.shock_pending = false
		_shockwave_blast()
	_nitro_sources(delta, is_grounded, fwd, right)
	if paint_material != null:
		paint_material.set_shader_param("nitro_glow", 1.5 if nitro.state != NitroSystem.State.IDLE else 0.0)

	# Engine, Braking, Lateral Grip
	if is_grounded and controls_enabled:
		var curve_mult: float = car_data.engine_force_curve.interpolate(clamp(speed_ratio, 0.0, 1.0)) if car_data.engine_force_curve != null else 1.0
		var drive_force: float = throttle_input * car_data.max_engine_force * curve_mult * nitro_mult
		var max_spd: float = (car_data.top_speed_kmh * nitro_mult) / 3.6
		if fwd_speed < max_spd or throttle_input < 0.0:
			add_central_force(fwd * drive_force)
		if brake_input > 0.05:
			var brake_dir: Vector3 = -fwd if fwd_speed > 1.0 else -fwd * 0.45
			add_central_force(brake_dir * brake_input * car_data.brake_force)

		# Lateral grip with drift modulation
		var lat_speed: float = linear_velocity.dot(right)
		var slip: float = clamp(abs(lat_speed) / max(4.0, abs(fwd_speed) + 1.0), 0.0, 1.0)
		var grip_val: float = car_data.lateral_grip_curve.interpolate(slip) if car_data.lateral_grip_curve != null else 0.85
		# Extra release while the slide is held: drift_slip_factor alone still lets the
		# tyres catch the car and the angle collapses.
		grip_val *= lerp(1.0, car_data.drift_slip_factor * 0.74, drift.grip_blend)
		if drift.is_drifting and throttle_input > 0.3:
			add_central_force(fwd * mass * 7.5 * drift.grip_blend)   # keeps the slide from scrubbing all the speed
		add_central_force(-right * lat_speed * mass * 6.5 * grip_val)

		# Arcade yaw steering torque
		var turn_authority: float = clamp(speed_kmh / 35.0, 0.0, 1.0)
		var yaw_target: float = -steer_input * 2.25 * turn_authority
		if drift.is_drifting or drift.exiting:
			yaw_target = drift.assist_yaw(steer_input) * turn_authority
		add_torque(global_transform.basis.y * (yaw_target - angular_velocity.y) * mass * 3.8)
	elif not is_grounded:
		# Gentle air stabilization
		angular_velocity.x = lerp(angular_velocity.x, 0.0, delta * 1.4)

	if _tail_mat != null:
		_tail_mat.emission_energy = 3.0 if brake_input > 0.05 else 1.2

	# Stunts
	var local_ang: Vector3 = global_transform.basis.xform_inv(angular_velocity)
	var stunts: Array = stunt_detector.step(delta, is_grounded, global_transform.origin.y, local_ang)
	for st in stunts:
		stunts_count += 1
		nitro.add_nitro(float(st["nitro"]), str(st["type"]))
		Events.emit_signal("stunt", self, str(st["type"]), int(st["value"]))

	# Gears, RPM, Audio, FX
	simulated_gear = int(clamp(1 + int(speed_ratio * 5.0), 1, 6))
	rpm_norm = clamp(fmod(speed_ratio * 5.0, 1.0) * 0.7 + 0.25, 0.12, 1.0)
	# Same gate the marks use: a car sliding through the air lays no marks, so it should
	# not squeal either.
	v_audio.update_audio(rpm_norm, speed_ratio, (drift.is_drifting or is_sliding) and is_grounded)
	fx.update_fx((drift.is_drifting or is_sliding) and is_grounded, nitro.state, global_transform.origin - fwd * 1.8, inventory != null and inventory.has_shield())

	if _debug_label != null and _debug_label.visible:
		_debug_label.text = "F3 DEBUG | %.0f km/h | Gear %d | Grounded %d/4 | Drift %s | Nitro %.0f (%d)" % [
			speed_kmh, simulated_gear, grounded_count, str(drift.is_drifting), nitro.amount, nitro.state
		]

func _read_player_inputs() -> void:
	if not controls_enabled:
		throttle_input = 0.0
		brake_input = 0.0
		steer_input = 0.0
		handbrake_input = false
		return
	if input_prefix != "" and not InputMap.has_action(input_prefix + "accelerate"):
		# seats 3 and 4 of a split screen have no input map yet: idle instead of an engine error on every frame
		throttle_input = 0.0
		brake_input = 0.0
		steer_input = 0.0
		handbrake_input = false
		return
	throttle_input = 1.0 if (Settings.assist_mode and not is_player_seat_two()) else Input.get_action_strength(input_prefix + "accelerate")
	brake_input = Input.get_action_strength(input_prefix + "brake")
	steer_input = Input.get_action_strength(input_prefix + "steer_right") - Input.get_action_strength(input_prefix + "steer_left")
	handbrake_input = Input.is_action_pressed(input_prefix + "handbrake")
	brake_just_pressed = Input.is_action_just_pressed(input_prefix + "brake")
	# Touch overlay feeds the main seat only; analog values override keyboard when touched.
	if input_prefix == "" and has_node("/root/TouchInput"):
		throttle_input = max(throttle_input, TouchInput.throttle)
		brake_input = max(brake_input, TouchInput.brake)
		if TouchInput.steer != 0.0:
			steer_input = TouchInput.steer
		handbrake_input = handbrake_input or TouchInput.handbrake
		var touch_brake: bool = TouchInput.consume_brake_press()
		brake_just_pressed = brake_just_pressed or touch_brake
	if InputMap.has_action("respawn") and Input.is_action_just_pressed("respawn") and not is_wrecked:
		respawn_at(_last_safe_transform)

func _on_body_entered(body: Node) -> void:
	if is_wrecked:
		return
	if body != null and body.has_method("trigger_wreck") and body != self:
		var other = body
		var rel_speed: float = (linear_velocity - other.linear_velocity).length() * 3.6
		if rel_speed >= 42.0 and (speed_kmh > other.speed_kmh + 15.0 or nitro.state == NitroSystem.State.SHOCKWAVE):
			if other.inventory != null and other.inventory.has_shield():
				# A shielded ram is not a takedown: no popup, no slow-mo, no boom sound.
				other._shield_absorb_cue()
				v_audio.play_oneshot("res://audio/sfx/shield_absorb.wav")
			else:
				takedowns_count += 1
				nitro.add_nitro(45.0, "TAKEDOWN")
				other.trigger_wreck(self)
				Events.emit_signal("takedown", self, other)
				v_audio.play_oneshot("res://audio/sfx/takedown_boom.wav")
				if is_player:
					Input.start_joy_vibration(0, 0.6, 0.8, 0.28)
	elif body is StaticBody:
		if OS.get_environment("DBGWALL") != "":
			print("[wall] ", body.name, " ", body.get_path(), " kmh=", speed_kmh, " pos=", global_transform.origin)
		# Shallow wall glance: preserve >= 85% speed with sparks
		var n: Vector3 = (global_transform.origin - body.global_transform.origin).normalized()
		n.y = 0.0
		if n.length() > 0.1:
			if inventory != null and inventory.has_shield():
				linear_velocity = StuntDetector.apply_wall_glance(linear_velocity, n.normalized(), 1.0)
				_shield_absorb_cue()
			else:
				linear_velocity = StuntDetector.apply_wall_glance(linear_velocity, n.normalized(), 0.90)
				fx.trigger_sparks(Vector3(0.9 * sign(steer_input if steer_input != 0.0 else 1.0), 0.4, 0.0))
				v_audio.play_oneshot("res://audio/sfx/impact_heavy.wav")

# The wreck blast is visual; this gives it the physical half so a takedown in a
# pack moves the cars around it without wrecking them. Impulse only: no damage,
# so it can never chain into a second wreck.
const BLAST_RADIUS: float = 9.0
const BLAST_PUSH_N: float = 1100.0

# Falloff for the wreck blast, pulled out so the numbers can be tested without
# running physics: full push next to the wreck, nothing at the radius.
func _blast_push_for(dist: float, dir: Vector3) -> Vector3:
	if dist >= BLAST_RADIUS:
		return Vector3.ZERO
	return dir * BLAST_PUSH_N * (1.0 - dist / BLAST_RADIUS)

func _takedown_blast() -> void:
	var origin: Vector3 = global_transform.origin
	for n in get_tree().get_nodes_in_group("vehicles"):
		if n == self or not (n is RigidBody):
			continue
		var v = n
		if v.get("is_wrecked") == true:
			continue
		var d: float = origin.distance_to(v.global_transform.origin)
		if d > BLAST_RADIUS:
			continue
		var dir: Vector3 = v.global_transform.origin - origin
		dir.y = 0.0
		if dir.length() < 0.1:
			dir = Vector3(0.0, 0.0, 1.0)
		v.apply_impulse(_blast_push_for(d, dir.normalized()), Vector3(0.0, 0.9 * (1.0 - d / BLAST_RADIUS), 0.0))

func trigger_wreck(attacker) -> void:
	if is_wrecked:
		return
	if attacker != self and inventory != null and inventory.has_shield():
		_shield_absorb_cue()
		return
	is_wrecked = true
	_destroyed = true
	inventory.health = 0.0
	inventory.shield_timer = 0.0
	_wreck_timer = DESTROY_TIME
	_wreck_xf = global_transform
	linear_damp = 3.0
	angular_damp = 3.0
	fx.trigger_explosion()
	_takedown_blast()
	apply_impulse(Vector3.ZERO, Vector3(0.0, mass * 2.0, 0.0))
	_set_smoke(true)
	update_damage_visual()
	if v_audio != null:
		v_audio.silence_engine()
	Events.emit_signal("car_destroyed", self)

# Elimination and other mode rules drop a car for good: wrecked on the spot, controls off,
# and it never respawns even when respawn-after-destroy is on in settings.
func eliminate_for_good() -> void:
	if eliminated:
		return
	eliminated = true
	controls_enabled = false
	if not is_wrecked:
		trigger_wreck(self)
	_wreck_timer = 1e9
	linear_damp = 4.0
	angular_damp = 4.0

func _set_smoke(on: bool) -> void:
	if _smoke == null:
		if not on:
			return
		_smoke = CPUParticles.new()
		_smoke.amount = 14
		_smoke.lifetime = 2.2
		_smoke.local_coords = false
		_smoke.direction = Vector3.UP
		_smoke.spread = 18.0
		_smoke.initial_velocity = 1.8
		_smoke.gravity = Vector3(0, 0.6, 0)
		_smoke.translation = Vector3(0, 0.9, 0)
		var m: SphereMesh = SphereMesh.new()
		m.radius = 0.55
		m.height = 1.1
		m.radial_segments = 8
		m.rings = 4
		var mat: SpatialMaterial = SpatialMaterial.new()
		mat.flags_unshaded = true
		mat.flags_transparent = true
		mat.albedo_color = Color(0.08, 0.08, 0.09, 0.55)
		m.material = mat
		_smoke.mesh = m
		add_child(_smoke)
	_smoke.emitting = on

# After DESTROY_TIME: respawn on the exact spot of destruction (heading kept, levelled), or stay down for good.
func _after_destroyed() -> void:
	if not Settings.respawn_after_destroy:
		eliminated = true
		_wreck_timer = 1e9
		Events.emit_signal("car_eliminated", self)
		return
	var f: Vector3 = -_wreck_xf.basis.z
	f.y = 0.0
	var yaw: float = atan2(-f.x, -f.z) if f.length() > 0.01 else 0.0
	_destroyed = false
	_set_smoke(false)
	var spot: Transform = Transform(Basis().rotated(Vector3.UP, yaw), _wreck_xf.origin)
	if not _spot_clear(spot):
		spot = road_pose_near(_wreck_xf.origin, spot)
	respawn_at(spot)
	inventory.health = inventory.max_health * 0.4
	inventory.shield_timer = 2.0
	update_damage_visual()

# A spot is clear when there is road below it and no static obstacle within 7 m straight ahead.
func _on_road(pos: Vector3) -> bool:
	if road_curve == null or road_curve.get_baked_length() < 10.0:
		return true
	var off: float = road_curve.get_closest_offset(pos)
	var c: Vector3 = road_curve.interpolate_baked(off, true)
	return Vector2(pos.x - c.x, pos.z - c.z).length() <= ROAD_HALF_WIDTH

func _spot_clear(xf: Transform) -> bool:
	if not is_inside_tree():
		return true
	if not _on_road(xf.origin):
		return false
	var space: PhysicsDirectSpaceState = get_world().direct_space_state
	var down = space.intersect_ray(xf.origin + Vector3(0, 1.5, 0), xf.origin + Vector3(0, -4.0, 0), [self])
	if down.empty() or down["normal"].y < 0.7:
		return false
	var ahead: Vector3 = -xf.basis.z
	var hit = space.intersect_ray(xf.origin + Vector3(0, 0.8, 0), xf.origin + Vector3(0, 0.8, 0) + ahead * 7.0, [self])
	if not hit.empty() and hit["collider"] is StaticBody:
		return false
	return true

# Nearest centreline point to pos, facing along the road. Falls back to the given pose without a curve.
func road_pose_near(pos: Vector3, fallback: Transform) -> Transform:
	if road_curve == null or road_curve.get_baked_length() < 10.0:
		return fallback
	var rlen: float = road_curve.get_baked_length()
	var off: float = road_curve.get_closest_offset(pos)
	var p0: Vector3 = road_curve.interpolate_baked(off, true)
	var p1: Vector3 = road_curve.interpolate_baked(fmod(off + 6.0, rlen), true)
	var d: Vector3 = p1 - p0
	d.y = 0.0
	if d.length() < 0.01:
		return fallback
	var yaw: float = atan2(-d.x, -d.z)
	return Transform(Basis().rotated(Vector3.UP, yaw), p0)

# Used by the playtest bot and the respawn button when the car is stuck: the clear spot nearest to the last safe pose.
func safe_respawn() -> void:
	var spot: Transform = _last_safe_transform
	if not _spot_clear(spot):
		spot = road_pose_near(spot.origin, spot)
	respawn_at(spot)

func respawn_at(t: Transform) -> void:
	is_wrecked = false
	linear_damp = _base_lin_damp
	angular_damp = _base_ang_damp
	_grace = 1.5
	_prev_lv = Vector3.ZERO
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform(t.basis.orthonormalized(), t.origin + Vector3(0.0, 0.6, 0.0))
	sleeping = false
	if v_audio != null:
		v_audio.restore_engine()


func pickup_powerup(powerup_id: String) -> bool:
	if inventory == null:
		return false
	return inventory.add_powerup(powerup_id)

func fire_active_powerup(forward: bool = true) -> String:
	if inventory == null:
		return ""
	var pid: String = inventory.consume_active()
	if pid == "":
		return ""
	v_audio.play_oneshot("res://audio/sfx/pu_%s.wav" % pid)
	if pid == "shield":
		inventory.shield_timer = 5.0
	elif pid == "repair":
		inventory.health = inventory.max_health
		update_damage_visual()
		fx.trigger_repair()
	elif pid == "boost":
		nitro.add_nitro(40.0)
		apply_impulse(Vector3.ZERO, -global_transform.basis.z * mass * 16.0)
		fx.trigger_boost()
	elif pid == "radial_shockwave":
		_fire_radial_shockwave()
	elif pid == "homing_triple":
		for off in [-0.10, 0.0, 0.10]:
			_spawn_projectile(pid, forward, float(off))
	else:
		_spawn_projectile(pid, forward, 0.0)
	v_audio.play_oneshot("res://audio/sfx/pu_%s.wav" % pid)
	Events.emit_signal("powerup_fired", self, pid, forward)
	return pid

func _spawn_projectile(pid: String, forward: bool, yaw_off: float) -> CombatProjectile:
	var proj: CombatProjectile = CombatProjectile.new()
	proj.powerup_id = pid
	proj.owner_car = self
	proj.target_car = _find_target(forward, pid == "leader_strike")
	var dir: Vector3 = (-global_transform.basis.z if forward else global_transform.basis.z).rotated(Vector3.UP, yaw_off)
	proj.velocity = dir * (110.0 if pid != "mine" else 26.0)
	proj.global_transform = Transform(global_transform.basis, global_transform.origin + dir * 3.5 + Vector3.UP * 0.8)
	get_parent().add_child(proj)
	return proj

# Radial shockwave: a real burst around the car - everything inside the radius
# takes damage that falls off with distance and gets shoved away from the blast.
func _fire_radial_shockwave() -> void:
	fx.trigger_shockwave()
	var radius: float = 14.0
	for c in get_parent().get_children():
		if c == self or not ("race_progress" in c) or c.get("is_wrecked") == true:
			continue
		var d: float = c.global_transform.origin.distance_to(global_transform.origin)
		if d > radius:
			continue
		var dmg: float = 15.0 + 45.0 * (1.0 - d / radius)
		if c.has_method("take_combat_hit"):
			c.take_combat_hit(self, dmg, "radial_shockwave")
		if c is RigidBody:
			var push: Vector3 = (c.global_transform.origin - global_transform.origin).normalized()
			c.apply_impulse(Vector3.ZERO, (push + Vector3.UP * 0.35) * c.mass * 7.0)

func _find_target(forward: bool, leader: bool) -> Node:
	var best: Node = null
	var best_score: float = -1e9
	var fwd: Vector3 = -global_transform.basis.z
	for c in get_parent().get_children():
		if c == self or not ("race_progress" in c) or c.is_wrecked:
			continue
		var to: Vector3 = c.global_transform.origin - global_transform.origin
		if leader:
			if c.race_progress > best_score:
				best_score = c.race_progress
				best = c
			continue
		var along: float = to.dot(fwd) * (1.0 if forward else -1.0)
		if along < 4.0 or along > 90.0 or abs(to.dot(global_transform.basis.x)) > 14.0:
			continue
		var score: float = -to.length()
		if score > best_score:
			best_score = score
			best = c
	return best

func take_combat_hit(attacker, damage: float, _powerup_id: String) -> void:
	if inventory != null and inventory.has_shield():
		_shield_absorb_cue()   # blue flash + ping, no damage
		return
	fx.trigger_sparks(Vector3(0.0, 0.9, 0.0))
	v_audio.play_oneshot("res://audio/sfx/impact_heavy.wav")
	hurt(damage, attacker)

# --- nitro sources and shockwave ---
var _air_t: float = 0.0
var _air_gain: float = 0.0
var _near_cd: Dictionary = {}

func _nitro_sources(delta: float, grounded: bool, fwd: Vector3, right: Vector3) -> void:
	if not grounded:
		_air_t += delta
		if _air_t > 0.35:
			var g: float = 7.0 * delta
			_air_gain += g
			nitro.add_nitro(g)
	else:
		if _air_gain >= 3.0 and is_player:
			Events.emit_signal("nitro_gain", self, _air_gain, "AIRTIME")
		_air_t = 0.0
		_air_gain = 0.0
	for k in _near_cd.keys():
		_near_cd[k] -= delta
		if _near_cd[k] <= 0.0:
			_near_cd.erase(k)
	if speed_kmh < 100.0 or not grounded:
		return
	var par: Node = get_parent()
	if par == null:
		return
	for c in par.get_children():
		if c == self or not ("race_progress" in c) or c.is_wrecked or _near_cd.has(c):
			continue
		var to: Vector3 = c.global_transform.origin - global_transform.origin
		var along: float = to.dot(fwd)
		var lat: float = abs(to.dot(right))
		if abs(along) < 4.0 and lat > 1.9 and lat < 3.4 and abs(to.y) < 1.5:
			if (linear_velocity - c.linear_velocity).length() * 3.6 > 20.0:
				_near_cd[c] = 2.5
				nitro.add_nitro(12.0, "NEAR MISS")

func _shockwave_blast() -> void:
	var par: Node = get_parent()
	if par == null:
		return
	for c in par.get_children():
		if c == self or not ("race_progress" in c) or c.is_wrecked:
			continue
		var to: Vector3 = c.global_transform.origin - global_transform.origin
		var d: float = to.length()
		if d > 16.0 or d < 0.1:
			continue
		var push: Vector3 = (to.normalized() + Vector3.UP * 0.25).normalized()
		c.apply_impulse(Vector3.ZERO, push * c.mass * lerp(14.0, 5.0, d / 16.0))
		c.hurt(35.0, self)
	Events.emit_signal("shockwave", self)
	if is_player:
		Input.start_joy_vibration(0, 0.8, 0.9, 0.35)

func _on_nitro_gained(amount: float, reason: String) -> void:
	Events.emit_signal("nitro_gain", self, amount, reason)
