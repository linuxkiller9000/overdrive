extends Node
var _n: int = 0
var _hud: Node
var _car: Node
var _hp: float = 100.0
var _car_path: String = ""
var _nit: float = 35.0
var _ns: int = 0
var _bt: float = 0.0
var _map: bool = false
var _extra: Array = []
var _frames: int = 8
var _out: String = "/tmp/hud.png"
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--hp="): _hp = float(a.substr(5))
		if a.begins_with("--nitro="): _nit = float(a.substr(8))
		if a.begins_with("--nstate="): _ns = int(a.substr(9))
		if a.begins_with("--btime="): _bt = float(a.substr(8))
		if a == "--map": _map = true
		if a.begins_with("--frames="): _frames = int(a.substr(9))
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--car="): _car_path = a.substr(6)
	if "--hi" in OS.get_cmdline_args():
		Settings.quality_preset = 2
		var pl: MeshInstance = MeshInstance.new()
		var pm: PlaneMesh = PlaneMesh.new(); pm.size = Vector2(800, 800)
		var mt: SpatialMaterial = SpatialMaterial.new(); mt.albedo_color = Color(0.25, 0.27, 0.3)
		pl.mesh = pm; pl.material_override = mt; pl.translation = Vector3(0, -0.2, 0)
		add_child(pl)
		var lt: DirectionalLight = DirectionalLight.new(); lt.rotation_degrees = Vector3(-50, 30, 0); add_child(lt)
		for i in range(3):
			var c2 = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
			c2.is_player = false; c2.mode = RigidBody.MODE_STATIC; add_child(c2); c2.translation = Vector3(-3 + i * 3, 0.5, 14 + i * 9); c2.set_physics_process(false)
	_hud = (load("res://ui/hud/RaceHUD.tscn") as PackedScene).instance()
	add_child(_hud)
	_car = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	_car.is_player = true
	if _car_path != "":
		_car.car_data = load(_car_path)
	add_child(_car)
	if "--hi" in OS.get_cmdline_args(): _car.mode = RigidBody.MODE_STATIC
	_car.pickup_powerup("homing_triple"); _car.pickup_powerup("shield")
	_car.nitro.amount = _nit; _car.nitro.state = _ns; _car.nitro.burn_time = _bt
	_car.inventory.cycle_slot(); _car.inventory.health = _hp / 100.0 * _car.inventory.max_health
func _setup_map() -> void:
	var cv: Curve3D = Curve3D.new()
	for i in range(40):
		var a: float = float(i) / 40.0 * TAU
		var r: float = 300.0 + 90.0 * sin(a * 3.0) + 60.0 * cos(a * 2.0)
		cv.add_point(Vector3(cos(a) * r * 1.5, 0, sin(a) * r))
	cv.add_point(cv.get_point_position(0))
	var cars: Array = [_car]
	for i in range(4):
		var c = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
		c.is_player = false
		add_child(c)
		var off: float = cv.get_baked_length() * (0.05 + 0.2 * i)
		c.translation = cv.interpolate_baked(off, true)
		c.race_progress = 1.0
		cars.append(c)
		_extra.append(c)
	_car.translation = cv.interpolate_baked(cv.get_baked_length() * 0.7, true)
	var q = cars[2]
	q.is_wrecked = true
	var pr: CombatProjectile = CombatProjectile.new()
	pr.owner_car = cars[1]; pr.target_car = _car
	add_child(pr)
	pr.translation = _car.translation + _car.global_transform.basis.xform(Vector3(-30, 0, 20))
	var pr2: CombatProjectile = CombatProjectile.new()
	pr2.owner_car = cars[3]; pr2.target_car = _car
	add_child(pr2)
	pr2.translation = _car.translation + _car.global_transform.basis.xform(Vector3(10, 0, -40))
	_hud.set_map_data(cv, cars, _car)

func _process(_d: float) -> void:
	if _map and _n == 2:
		_setup_map()
	_n += 1
	_car.nitro.amount = _nit; _car.nitro.state = _ns; _car.nitro.burn_time = _bt; _car.set_physics_process(false)
	_hud.update_hud(_car, 3, 8, 3, 61.2, false)
	if _n == _frames:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y(); img.save_png(_out)
		if _hud._mirror != null and _hud._mirror._vp != null:
			_hud._mirror._vp.get_texture().get_data().save_png(_out + ".mirror.png")
			print("[mirror] cam ", _hud._mirror._cam.global_transform.origin, " cars ", _car.global_transform.origin)
		get_tree().quit()
