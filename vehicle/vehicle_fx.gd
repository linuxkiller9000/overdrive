class_name VehicleFX
extends Spatial
# World FX for one car. Everything sits inside the six-colour palette and runs on
# GLES2/mobile budgets: soft additive glow sprites (procedural radial texture),
# fresnel shield, expanding smoke, shockwave ring, screen-edge boost streaks.

var sparks: CPUParticles           # impact burst, gold glow dots
var drift_sparks: CPUParticles     # underbody gold spray while drifting
var tire_smoke: CPUParticles
var tire_smoke_r: CPUParticles
var exhaust_flames: CPUParticles   # orange flame cone
var flame_core: CPUParticles       # white-hot core inside the cone
var nitro_streaks: CPUParticles    # blue glow trail
var shield_mesh: MeshInstance      # fresnel rim shader
var repair_glow: CPUParticles      # gold fountain
var boom_a: CPUParticles           # takedown: orange blast
var boom_b: CPUParticles           # takedown: red secondaries
var boom_flash: CPUParticles       # takedown: white-orange light flash
var absorb_burst: CPUParticles     # shield absorbs a hit: blue spray
var ring: MeshInstance             # ground shockwave ring
var _skids: Node = null            # shared SkidMarks node for the whole scene
var _surface_done: bool = false
var _skid_tint: Color = Color(0.02, 0.02, 0.025)
var _skid_alpha: float = 0.62
var _skid_width: float = 0.34
var debug_force_marking: bool = false   # dev harness only: pretend the car is sliding
var _prev_nitro_state: int = NitroSystem.State.IDLE
var _flash_rect: ColorRect = null
var _streak_l: Sprite = null
var _streak_r: Sprite = null
var _glow_tex: ImageTexture = null
var _smoke_tex: ImageTexture = null
var _ring_tex: ImageTexture = null
var _pulse_t: float = 0.0
var _ring_t: float = -1.0          # >= 0 while the shockwave ring animates
const SkidMarksScript = preload("res://vfx/skid_marks.gd")
const BASE_EXHAUST_VEL: float = 12.0
const COL_SPARK: Color = Color("#D4AF37")    # gold
const COL_FLAME: Color = Color("#E8761A")    # orange
const COL_NITRO: Color = Color("#1E5AC8")    # blue
const COL_BOOM: Color = Color("#D42A1E")     # red

func _ready() -> void:
	_glow_tex = _make_glow_texture()
	_ring_tex = _make_ring_texture()
	_smoke_tex = _make_smoke_texture()
	sparks = _make_glow_particles(COL_SPARK, 0.45, 9.0, 0.30)
	tire_smoke = _make_smoke()
	tire_smoke.translation = Vector3(-0.90, 0.25, 1.38)
	tire_smoke_r = _make_smoke()
	tire_smoke_r.translation = Vector3(0.90, 0.25, 1.38)
	drift_sparks = _make_glow_particles(COL_SPARK, 0.35, 5.0, 0.22)
	drift_sparks.direction = Vector3(0.0, 0.65, 1.0)
	drift_sparks.gravity = Vector3(0.0, -14.0, 0.0)
	drift_sparks.translation = Vector3(0.0, 0.15, 1.2)
	exhaust_flames = _make_glow_particles(COL_FLAME, 0.22, BASE_EXHAUST_VEL, 0.55)
	exhaust_flames.spread = 14.0
	exhaust_flames.translation = Vector3(0.0, 0.35, 2.25)
	flame_core = _make_glow_particles(Color(1.0, 0.92, 0.75), 0.16, BASE_EXHAUST_VEL * 0.7, 0.34)
	flame_core.spread = 8.0
	flame_core.translation = Vector3(0.0, 0.35, 2.25)
	nitro_streaks = _make_glow_particles(COL_NITRO, 0.38, 7.0, 0.40)
	nitro_streaks.spread = 10.0
	nitro_streaks.direction = Vector3(0.0, 0.05, 1.0)
	nitro_streaks.translation = Vector3(0.0, 0.55, 2.35)
	_shield_build()
	_ring_build()
	repair_glow = _make_burst(COL_SPARK, 30, 4.0, Vector3(0.0, 1.0, 0.0), 40.0, Vector3(0.0, 2.0, 0.0), 1.3, 0.42)
	boom_a = _make_burst(COL_FLAME, 26, 8.0, Vector3(0.0, 0.5, 0.0), 100.0, Vector3(0.0, -5.0, 0.0), 0.7, 0.62)
	boom_b = _make_burst(COL_BOOM, 18, 6.0, Vector3(0.0, 0.7, 0.0), 150.0, Vector3(0.0, -4.0, 0.0), 0.9, 0.42)
	boom_flash = _make_burst(Color(1.0, 0.85, 0.55), 3, 0.5, Vector3(0.0, 1.0, 0.0), 180.0, Vector3.ZERO, 0.28, 4.2)
	absorb_burst = _make_burst(COL_NITRO, 14, 6.0, Vector3(0.0, 0.6, 0.0), 160.0, Vector3.ZERO, 0.45, 0.5)

	var parent_car = get_parent()
	if parent_car != null and parent_car.get("is_player") == true:
		var cl: CanvasLayer = CanvasLayer.new()
		cl.layer = 45
		_flash_rect = ColorRect.new()
		_flash_rect.anchor_right = 1.0
		_flash_rect.anchor_bottom = 1.0
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
		cl.add_child(_flash_rect)
		_streak_l = _make_edge_streak(cl, false)
		_streak_r = _make_edge_streak(cl, true)
		add_child(cl)
	apply_quality_budget()

# ---------- procedural textures ----------

func _make_glow_texture() -> ImageTexture:
	var img: Image = Image.new()
	img.create(64, 64, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(64):
		for x in range(64):
			var d: float = Vector2(float(x) - 31.5, float(y) - 31.5).length() / 32.0
			var a: float = clamp(1.0 - d, 0.0, 1.0)
			a = pow(a, 2.4)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img)
	return tex

func _make_smoke_texture() -> ImageTexture:
	# A lumpy soft puff: wide smooth falloff with a few off-centre lobes so it does not read as a
	# glow dot. Grey-white, alpha only carries the shape.
	var img: Image = Image.new()
	img.create(64, 64, false, Image.FORMAT_RGBA8)
	img.lock()
	var lobes: Array = [Vector3(0.0, 0.0, 0.62), Vector3(0.28, 0.1, 0.4), Vector3(-0.22, 0.22, 0.38), Vector3(0.05, -0.3, 0.36), Vector3(-0.3, -0.12, 0.3)]
	for y in range(64):
		for x in range(64):
			var u: float = (float(x) - 31.5) / 32.0
			var v: float = (float(y) - 31.5) / 32.0
			var a: float = 0.0
			for l in lobes:
				var d: float = Vector2(u - l.x, v - l.y).length() / l.z
				var f: float = clamp(1.0 - d, 0.0, 1.0)
				a = max(a, f * f * (3.0 - 2.0 * f))
			var edge: float = clamp((1.0 - Vector2(u, v).length()) * 4.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.86, 0.87, 0.89, a * edge))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img)
	return tex

func _make_ring_texture() -> ImageTexture:
	var img: Image = Image.new()
	img.create(128, 128, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(128):
		for x in range(128):
			var d: float = Vector2(float(x) - 63.5, float(y) - 63.5).length() / 64.0
			var band: float = 1.0 - clamp(abs(d - 0.72) / 0.16, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(band, 1.6)))
	img.unlock()
	var tex: ImageTexture = ImageTexture.new()
	tex.create_from_image(img)
	return tex

# ---------- builders ----------

func _glow_material(col: Color, additive: bool) -> SpatialMaterial:
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	if additive:
		mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.albedo_color = col
	mat.albedo_texture = _glow_tex
	return mat

func _fade_ramp() -> Gradient:
	# additive sprites fade to black (additive black = invisible)
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0, 0, 0, 1))
	return g

func _make_glow_particles(col: Color, lifetime_s: float, vel: float, quad: float) -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.lifetime = lifetime_s
	p.initial_velocity = vel
	p.direction = Vector3(0.0, 0.2, 1.0)
	p.spread = 26.0
	p.color_ramp = _fade_ramp()
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(quad, quad)
	mesh.material = _glow_material(col, true)
	p.mesh = mesh
	add_child(p)
	return p

func _make_smoke() -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.lifetime = 1.3
	p.local_coords = false                  # puffs stay where the tyre left them, so the car drags a plume
	p.initial_velocity = 1.6
	p.damping = 2.2                         # and stop dead instead of riding along
	p.direction = Vector3(0.0, 0.3, 1.0)    # back and a little up, in the car's frame at the moment of spawn
	p.spread = 40.0
	p.gravity = Vector3(0.0, 0.7, 0.0)      # hot air lifts the puff
	p.angle = 180.0
	p.angle_random = 1.0
	p.angular_velocity = 25.0
	p.angular_velocity_random = 1.0
	p.scale_amount_random = 0.35
	var scale_curve: Curve = Curve.new()    # puffs swell as they drift off
	scale_curve.add_point(Vector2(0.0, 0.45))
	scale_curve.add_point(Vector2(1.0, 1.9))
	p.scale_amount_curve = scale_curve
	var ramp: Gradient = Gradient.new()     # normal blend: fade alpha out
	ramp.set_color(0, Color(1, 1, 1, 0.42))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(2.3, 2.3)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.vertex_color_use_as_albedo = true
	mat.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	mat.particles_anim_h_frames = 1
	mat.particles_anim_v_frames = 1
	mat.albedo_texture = _smoke_tex
	mesh.material = mat
	p.mesh = mesh
	add_child(p)
	return p

func _make_burst(col: Color, n: int, vel: float, dir: Vector3, spread_deg: float, grav: Vector3, life: float, quad: float) -> CPUParticles:
	var p: CPUParticles = CPUParticles.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = n
	p.lifetime = life
	p.initial_velocity = vel
	p.direction = dir
	p.spread = spread_deg
	p.gravity = grav
	p.emission_shape = CPUParticles.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.color_ramp = _fade_ramp()
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(quad, quad)
	mesh.material = _glow_material(col, true)
	p.mesh = mesh
	p.translation = Vector3(0.0, 0.6, 0.3)
	add_child(p)
	return p

func _shield_build() -> void:
	var sh: Shader = Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform vec4 tint : hint_color = vec4(0.12, 0.35, 0.78, 1.0);\nuniform float rim_power : hint_range(1.0, 6.0) = 3.6;\nuniform float flash : hint_range(0.0, 1.0) = 0.0;\nvoid fragment() {\n\tfloat f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), rim_power);\n\tfloat core = pow(1.0 - f, 3.0);\n\tALBEDO = tint.rgb * (0.05 + 2.6 * f + 0.3 * flash * (1.0 - f)) + vec3(1.0, 0.97, 0.92) * flash * core * 0.45;\n\tALPHA = clamp(0.02 + 1.2 * f + 0.3 * flash * core, 0.0, 1.0);\n}\n"
	var smat: ShaderMaterial = ShaderMaterial.new()
	smat.shader = sh
	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 2.35
	smesh.height = 4.7
	smesh.radial_segments = 24
	smesh.rings = 12
	shield_mesh = MeshInstance.new()
	shield_mesh.mesh = smesh
	shield_mesh.material_override = smat
	shield_mesh.translation = Vector3(0.0, 0.7, 0.0)
	shield_mesh.visible = false
	add_child(shield_mesh)

func _ring_build() -> void:
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	mat.albedo_color = Color(COL_FLAME.r, COL_FLAME.g, COL_FLAME.b, 0.0)
	mat.albedo_texture = _ring_tex
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	ring = MeshInstance.new()
	ring.mesh = pm
	ring.material_override = mat
	ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ring.set_as_toplevel(true)
	ring.visible = false
	add_child(ring)

func _make_edge_streak(cl: CanvasLayer, right: bool) -> Sprite:
	var sp: Sprite = Sprite.new()
	sp.texture = _glow_tex
	var cm: CanvasItemMaterial = CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = cm
	sp.modulate = Color(COL_NITRO.r, COL_NITRO.g, COL_NITRO.b, 0.0)
	sp.scale = Vector2(2.2, 9.0)
	sp.rotation = (0.22 if right else -0.22)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	sp.position = Vector2((vp.x - 40.0) if right else 40.0, vp.y * 0.5)
	cl.add_child(sp)
	return sp

# ---------- runtime ----------

func _process(delta: float) -> void:
	if _flash_rect != null and _flash_rect.color.a > 0.001:
		_flash_rect.color.a = max(0.0, _flash_rect.color.a - delta * 1.8)
	if shield_mesh != null:
		_pulse_t += delta * 5.0
		var sc: float = 1.0 + 0.03 * sin(_pulse_t)
		shield_mesh.scale = Vector3(sc, sc, sc)
		var fl = (shield_mesh.material_override as ShaderMaterial).get_shader_param("flash")
		if fl == null:
			fl = 0.0
		if fl > 0.003:
			(shield_mesh.material_override as ShaderMaterial).set_shader_param("flash", fl * max(0.0, 1.0 - delta * 9.0))
	if _ring_t >= 0.0:
		_ring_t += delta
		var k: float = _ring_t / 0.55
		if k >= 1.0:
			_ring_t = -1.0
			ring.visible = false
		else:
			var r: float = 2.0 + 14.0 * k
			ring.scale = Vector3(r, r, r)
			(ring.material_override as SpatialMaterial).albedo_color.a = 0.85 * (1.0 - k)

func apply_quality_budget() -> void:
	var budget: int = Settings.get_particle_budget()
	sparks.amount = max(8, budget / 2)
	drift_sparks.amount = max(8, budget / 2)
	tire_smoke.amount = max(40, budget * 2)
	tire_smoke_r.amount = max(40, budget * 2)
	exhaust_flames.amount = max(10, budget / 2)
	flame_core.amount = max(6, budget / 3)
	nitro_streaks.amount = max(8, budget / 2)

func update_fx(is_drifting: bool, nitro_state: int, rear_pos: Vector3, shield_active: bool = false) -> void:
	is_drifting = is_drifting or debug_force_marking
	shield_mesh.visible = shield_active
	var spd: float = 0.0
	var car: Node = get_parent()
	if car != null and car.get("speed_kmh") != null:
		spd = float(car.get("speed_kmh"))
	var smoke_on: bool = is_drifting and _smoke_slot_ok()
	tire_smoke.emitting = smoke_on
	tire_smoke_r.emitting = smoke_on
	drift_sparks.emitting = is_drifting and spd > 30.0
	exhaust_flames.emitting = (nitro_state != NitroSystem.State.IDLE)
	flame_core.emitting = (nitro_state != NitroSystem.State.IDLE)
	if nitro_state == NitroSystem.State.SHOCKWAVE:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 2.2
	elif nitro_state == NitroSystem.State.PERFECT:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 1.6
	elif nitro_state == NitroSystem.State.NORMAL:
		exhaust_flames.initial_velocity = BASE_EXHAUST_VEL * 1.0
	if _flash_rect != null and nitro_state != NitroSystem.State.IDLE and _prev_nitro_state == NitroSystem.State.IDLE:
		_flash_rect.color.a = 0.28
	_prev_nitro_state = nitro_state
	nitro_streaks.emitting = (nitro_state == NitroSystem.State.PERFECT or nitro_state == NitroSystem.State.SHOCKWAVE)
	var streak_on: bool = nitro_state != NitroSystem.State.IDLE
	if _streak_l != null:
		var a: float = 0.16 if streak_on else 0.0
		_streak_l.modulate.a = a
		_streak_r.modulate.a = a
	_lay_skids(is_drifting)
	if not is_drifting and _skids != null and is_instance_valid(_skids):
		_skids.smoke_release(get_instance_id())

func trigger_sparks(local_pos: Vector3) -> void:
	sparks.translation = local_pos
	sparks.restart()
	sparks.emitting = true

func trigger_repair() -> void:
	repair_glow.restart()

func shield_absorb() -> void:
	absorb_burst.restart()
	(shield_mesh.material_override as ShaderMaterial).set_shader_param("flash", 1.0)

func shield_break() -> void:
	absorb_burst.restart()
	(shield_mesh.material_override as ShaderMaterial).set_shader_param("flash", 0.7)

func trigger_boost() -> void:
	# blue burst behind the car when the boost power-up fires
	absorb_burst.translation = Vector3(0.0, 0.5, 2.2)
	absorb_burst.restart()

func trigger_shockwave() -> void:
	boom_flash.restart()
	absorb_burst.restart()
	ring.translation = (get_parent() as Spatial).global_transform.origin + Vector3(0.0, 0.12, 0.0)
	ring.scale = Vector3(2.0, 2.0, 2.0)
	ring.visible = true
	_ring_t = 0.0

func trigger_explosion() -> void:
	boom_a.restart()
	boom_b.restart()
	boom_flash.restart()
	trigger_sparks(Vector3(0.0, 0.6, 0.0))
	ring.translation = (get_parent() as Spatial).global_transform.origin + Vector3(0.0, 0.12, 0.0)
	ring.scale = Vector3(2.0, 2.0, 2.0)
	ring.visible = true
	_ring_t = 0.0

func _smoke_slot_ok() -> bool:
	# scene-wide cap on cars that smoke at once: 2 at low, 3 at medium, 4 at high
	var id: int = get_instance_id()
	if _skids == null or not is_instance_valid(_skids):
		var found: Array = get_tree().get_nodes_in_group("skid_marks")
		if found.size() == 0:
			return true
		_skids = found[0]
	var cap: int = 2 if Settings.get_particle_budget() <= 24 else (3 if Settings.get_particle_budget() <= 64 else 4)
	var car: Node = get_parent()
	var is_pl: bool = car != null and car.get("is_player") == true
	return _skids.smoke_ok(id, is_pl, cap)

func _resolve_surface() -> void:
	# What the car is driving on decides how its tyres mark and smoke. The themed track builder
	# puts its scene root in the group surface_<theme>; anything else (the neon tracks) is plain tarmac.
	_surface_done = true
	var t: SceneTree = get_tree()
	var smoke_col: Color = Color(0.72, 0.73, 0.76)
	var smoke_a: float = 0.38
	var smoke_scale: float = 1.0
	if t.get_nodes_in_group("surface_snowy").size() > 0:
		_skid_tint = Color(0.50, 0.55, 0.63)    # packed, rutted snow: a darker grey-blue track
		_skid_alpha = 0.50
		_skid_width = 0.40
		smoke_col = Color(1.0, 1.0, 1.0)         # white spray
		smoke_a = 0.55
	elif t.get_nodes_in_group("surface_desert").size() > 0:
		_skid_tint = Color(0.62, 0.48, 0.30)    # scuffed, dust-covered track
		_skid_alpha = 0.40
		_skid_width = 0.38
		smoke_col = Color(0.88, 0.72, 0.48)      # warm dust
		smoke_a = 0.55
		smoke_scale = 1.35
	elif t.get_nodes_in_group("surface_rainy").size() > 0 or t.get_nodes_in_group("surface_docks").size() > 0:
		_skid_tint = Color(0.01, 0.012, 0.02)   # wet tarmac: darker, softer
		_skid_alpha = 0.46
		smoke_col = Color(0.78, 0.82, 0.88)      # spray more than smoke
		smoke_a = 0.30
	for sp in [tire_smoke, tire_smoke_r]:
		var m: Mesh = (sp as CPUParticles).mesh
		(m.material as SpatialMaterial).albedo_color = smoke_col
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1, 1, 1, smoke_a))
		g.set_color(1, Color(1, 1, 1, 0.0))
		(sp as CPUParticles).color_ramp = g
		(sp as CPUParticles).scale_amount = smoke_scale

func _lay_skids(marking: bool) -> void:
	if marking and not _surface_done:
		_resolve_surface()
	# Real tyre marks: one ribbon per grounded rear wheel, laid where the tyre touches the road.
	var car: Node = get_parent()
	if car == null:
		return
	if _skids == null or not is_instance_valid(_skids):
		var found: Array = get_tree().get_nodes_in_group("skid_marks")
		_skids = found[0] if found.size() > 0 else null
		if _skids == null:
			var root: Node = get_tree().current_scene
			if root == null:
				root = get_tree().get_root()
			var sm: Node = SkidMarksScript.new()
			root.add_child(sm)
			_skids = sm
	var wheels: Array = car.get("wheels")
	if wheels == null:
		return
	var right: Vector3 = (car as Spatial).global_transform.basis.x
	var base: int = car.get_instance_id() * 4
	var side: int = 0
	for w in wheels:
		if w.is_front:
			continue
		var sid: int = base + side
		side += 1
		if marking and w.is_grounded:
			_skids.lay(sid, w.contact_point, w.contact_normal, right, _skid_width, _skid_alpha, _skid_tint)
		else:
			_skids.release(sid)

func _exit_tree() -> void:
	# free the scene-wide smoke slot if this car goes away while smoking
	if _skids != null and is_instance_valid(_skids):
		_skids.smoke_release(get_instance_id())
