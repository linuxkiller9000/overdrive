extends Node
var _n: int = 0
var _cars: Array = []
func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.55, 0.65)
	e.ambient_light_color = Color(0.7, 0.72, 0.75); e.ambient_light_energy = 0.8
	env.environment = e; add_child(env)
	var l := DirectionalLight.new(); l.rotation_degrees = Vector3(-50, -35, 0); add_child(l)
	var ids = ["branded/m3_e46", "branded/aventador", "branded/wrangler"]
	var hp = [100.0, 60.0, 25.0]

	var cam := Camera.new(); add_child(cam)
	for r in range(3):
		for c in range(3):
			var v = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
			var parts = ids[c].split("/")
			v.car_data = load("res://cars_%s/%s/%s.tres" % [parts[0], parts[1], parts[1]])
			v.mode = RigidBody.MODE_STATIC
			add_child(v)
			v.global_transform.origin = Vector3((c - 1) * 5.0, 0, 0 - r * 0.0)
			_cars.append(v)
	# one row: three cars at 100 / 60 / 25 via per-car health
	for i in range(_cars.size()):
		if i >= 3: _cars[i].queue_free()
	for i in range(3):
		_cars[i].is_player = false
		_cars[i].inventory.health = hp[i]
		_cars[i]._dmg_shown = -1
		_cars[i].update_damage_visual()
	cam.global_transform = Transform(Basis(), Vector3(-1.5, 3.2, -11)).looking_at(Vector3(0, 0.8, 0), Vector3.UP)
	cam.fov = 55
	cam.translation = Vector3(-1.5, 2.6, 8.5)
	cam.look_at(Vector3(0, 0.9, 0), Vector3.UP)
func _process(_d: float) -> void:
	_n += 1
	if _n == 10:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y(); img.save_png("/tmp/dmg.png"); get_tree().quit()
