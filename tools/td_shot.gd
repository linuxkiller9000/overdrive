extends Node
# Takedown cam check: two cars on a plane, fire the takedown, save a frame mid-slow-mo, report time_scale over time.
var cam
var a
var b
var t0: int = 0
var shot: bool = false
var min_scale: float = 9.0
var out: String = "/tmp/td.png"
func _ready() -> void:
	for x in OS.get_cmdline_args():
		if x.begins_with("--out="): out = x.substr(6)
	var world := Spatial.new(); add_child(world)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.65, 0.85); e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.7; env.environment = e; world.add_child(env)
	var sun := DirectionalLight.new(); sun.rotation_degrees = Vector3(-50, 30, 0); world.add_child(sun)
	var ground := StaticBody.new(); var cs := CollisionShape.new(); var ps := PlaneShape.new(); ps.plane = Plane(Vector3.UP, 0.0); cs.shape = ps; ground.add_child(cs)
	var mi := MeshInstance.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); mi.mesh = pm; var gm := SpatialMaterial.new(); gm.albedo_color = Color(0.25, 0.26, 0.28); mi.material_override = gm; ground.add_child(mi)
	world.add_child(ground)
	var vp: PackedScene = load("res://vehicle/Vehicle.tscn")
	a = vp.instance(); a.is_player = false; a.car_data = load("res://cars_branded/m3_e46/m3_e46.tres"); world.add_child(a)
	b = vp.instance(); b.is_player = false; b.car_data = load("res://cars_branded/aventador/aventador.tres"); world.add_child(b)
	a.translation = Vector3(0, 0.5, 0); b.translation = Vector3(0, 0.5, -9)
	cam = ChaseCamera.new(); cam.current = true; cam.far = 600.0; world.add_child(cam)
	cam.target = a
	a.race_progress = 1.0
	cam.translation = Vector3(0, 3, 6)
	t0 = OS.get_ticks_msec()
func _physics_process(_d: float) -> void:
	var t: int = OS.get_ticks_msec() - t0
	a._grace = 99.0; b._grace = 99.0
	if t > 600 and not b.is_wrecked and min_scale == 9.0:
		b.trigger_wreck(a)
		Events.emit_signal("takedown", a, b)
	min_scale = min(min_scale, Engine.time_scale) if t > 600 else min_scale
	if t > 1500 and not shot:
		shot = true
		var img: Image = get_viewport().get_texture().get_data(); img.flip_y(); img.save_png(out)
		print("[td] scale at 0.9 s into takedown: ", Engine.time_scale)
	if t > 3200:
		print("[td] min time_scale ", min_scale, " final ", Engine.time_scale)
		print("[td] RESULT ", "PASS" if min_scale < 0.35 and abs(Engine.time_scale - 1.0) < 0.01 else "FAIL")
		Engine.time_scale = 1.0
		get_tree().quit()
