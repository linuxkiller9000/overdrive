extends Node
# Power-up evidence: triple bolts in flight, boost burst, radial shockwave ring.
var _n: int = 0
var _a = null
var _b = null

func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_color = Color(0.7, 0.72, 0.75); e.ambient_light_energy = 0.7
	env.environment = e; add_child(env)
	var l := DirectionalLight.new(); l.rotation_degrees = Vector3(-50, -35, 0); add_child(l)
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	_a = ps.instance(); _a.car_data = load("res://cars_branded/aventador/aventador.tres"); _a.mode = RigidBody.MODE_STATIC
	add_child(_a); _a.global_transform = Transform(Basis(), Vector3(0, 0, 0))
	_a.look_at(Vector3(16.0, 0.0, 0.0), Vector3.UP)
	_b = ps.instance(); _b.car_data = load("res://cars_branded/e30/e30.tres"); _b.mode = RigidBody.MODE_STATIC
	add_child(_b); _b.global_transform = Transform(Basis(), Vector3(16.0, 0, 0))
	_b.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	var cam := Camera.new(); add_child(cam)
	cam.translation = Vector3(8.0, 5.5, 16.0)
	cam.look_at(Vector3(8.0, 0.8, 0.0), Vector3.UP)
	cam.fov = 52
	cam.current = true

func _process(_d: float) -> void:
	_n += 1
	if _n == 6:
		_a.inventory.slots = ["homing_triple"]; _a.inventory.active_index = 0
		_a.fire_active_powerup(true)
		_b.inventory.slots = ["boost"]; _b.inventory.active_index = 0
		_b.fire_active_powerup(true)
	if _n == 13:
		var img: Image = get_viewport().get_texture().get_data(); img.flip_y(); img.save_png("/tmp/pu_bolts.png")
	if _n == 34:
		_a.inventory.slots = ["radial_shockwave"]; _a.inventory.active_index = 0
		_a.fire_active_powerup(true)
	if _n == 40:
		var img2: Image = get_viewport().get_texture().get_data(); img2.flip_y(); img2.save_png("/tmp/pu_shock.png")
		get_tree().quit()
