extends Node
# Absorbed-hit evidence: a shielded car takes real rapid_bolts fire from another
# car. Capture the frames where the bolts land: blue absorb flash + spray.
var _n: int = 0
var _def = null
var _fired: bool = false

func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_color = Color(0.7, 0.72, 0.75); e.ambient_light_energy = 0.7
	env.environment = e; add_child(env)
	var l := DirectionalLight.new(); l.rotation_degrees = Vector3(-50, -35, 0); add_child(l)
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	_def = ps.instance()
	_def.car_data = load("res://cars_branded/aventador/aventador.tres")
	_def.mode = RigidBody.MODE_STATIC
	add_child(_def)
	_def.global_transform = Transform(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	_def.inventory.shield_timer = 30.0
	var att = ps.instance()
	att.car_data = load("res://cars_branded/e30/e30.tres")
	att.mode = RigidBody.MODE_STATIC
	add_child(att)
	att.global_transform = Transform(Basis(Vector3.UP, -PI * 0.5), Vector3(-14.0, 0.0, 0.0))
	att.inventory.slots = ["rapid_bolts"]
	att.inventory.active_index = 0
	att.set_meta("fire_me", true)
	set_meta("att", att.get_instance_id())
	var cam := Camera.new(); add_child(cam)
	cam.translation = Vector3(-6.0, 2.4, 7.5)
	cam.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)
	cam.fov = 50
	cam.current = true

func _process(_d: float) -> void:
	_n += 1
	if _n == 8 and not _fired:
		_fired = true
		var att = instance_from_id(get_meta("att"))
		att.fire_active_powerup(true)
	if _n >= 14 and _n <= 26 and _n % 2 == 0:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png("/tmp/shield_%d.png" % _n)
	if _n > 30:
		get_tree().quit()
