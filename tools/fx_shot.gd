extends Node
# FX sheet: two cars side by side, all new world FX firing. Left car: shield
# bubble + nitro flames/streaks + repair burst. Right car: takedown explosion +
# drift smoke. Camera pinned 3/4 front. Captures at fixed frames.
var _n: int = 0
var _left = null
var _right = null
var _done_a: bool = false
var _done_b: bool = false

func _ready() -> void:
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_color = Color(0.7, 0.72, 0.75); e.ambient_light_energy = 0.7
	env.environment = e; add_child(env)
	var l := DirectionalLight.new(); l.rotation_degrees = Vector3(-50, -35, 0); add_child(l)
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	_left = ps.instance()
	_left.car_data = load("res://cars_branded/aventador/aventador.tres")
	_left.mode = RigidBody.MODE_STATIC
	add_child(_left)
	_left.global_transform.origin = Vector3(-3.2, 0, 0)
	_right = ps.instance()
	_right.car_data = load("res://cars_branded/e30/e30.tres")
	_right.mode = RigidBody.MODE_STATIC
	add_child(_right)
	_right.global_transform.origin = Vector3(3.2, 0, 0)
	var cam := Camera.new(); add_child(cam)
	cam.translation = Vector3(0.0, 3.0, 9.5)
	cam.look_at(Vector3(0.0, 0.9, 0.0), Vector3.UP)
	cam.fov = 50
	cam.current = true

func _process(_d: float) -> void:
	_n += 1
	if _n == 6:
		# shield on, nitro at max stage, drift smoke; bursts fire once here
		_left.fx.update_fx(false, NitroSystem.State.SHOCKWAVE, _left.global_transform.origin, true)
		_left.fx.trigger_repair()
		_right.fx.trigger_explosion()
		_right.fx.update_fx(true, NitroSystem.State.IDLE, _right.global_transform.origin, false)
	elif _n > 6:
		_left.fx.update_fx(false, NitroSystem.State.SHOCKWAVE, _left.global_transform.origin, true)
		_right.fx.update_fx(true, NitroSystem.State.IDLE, _right.global_transform.origin, false)
	if _n == 22 and not _done_a:
		_done_a = true
		_save("/tmp/fx_a.png")
	if _n == 40 and not _done_b:
		_done_b = true
		_save("/tmp/fx_b.png")
		get_tree().quit()

func _save(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
