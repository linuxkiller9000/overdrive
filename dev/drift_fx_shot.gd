extends Node
# Dev capture of the drift FX: same flat-plane drift as tools/drift_test, with a camera
# and two screenshots so the tyre smoke and skid marks can be seen.
# Headless drift check on a flat plane: accelerate, handbrake-initiate with steer, hold, release, measure.
var world: Spatial
var car
var t: float = 0.0
var phase: int = 0
var log_rows: Array = []
var max_slip: float = 0.0
var hold_slips: Array = []
var speed_start: float = 0.0
var speed_hold_end: float = 0.0
var nitro_start: float = 0.0
var nitro_gain: float = 0.0
var exit_t: float = -1.0
var exit_slip_after: float = 9.0
var mode: String = "handbrake"
var res: Dictionary = {}
var cam: Camera = null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--mode="): mode = a.substr(7)
	Engine.time_scale = 1.0
	world = Spatial.new(); add_child(world)
	var ground := StaticBody.new()
	var cs := CollisionShape.new(); var bx := PlaneShape.new(); bx.plane = Plane(Vector3.UP, 0.0); cs.shape = bx
	ground.add_child(cs); world.add_child(ground); ground.translation = Vector3(0, 0, 0)
	car = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	car.car_data = load("res://data/cars/vortex_rs.tres" if mode == "v" else "res://cars_branded/m3_e46/m3_e46.tres")
	car.controls_enabled = true
	car.is_player = false
	world.add_child(car)
	car.translation = Vector3(0, 1.0, 0)
	cam = Camera.new()
	cam.fov = 55.0
	world.add_child(cam)
	cam.translation = Vector3(7.5, 4.2, 8.5)
	cam.look_at_from_position(Vector3(7.5, 4.2, 8.5), Vector3(0, 0.8, 0), Vector3.UP)
	cam.current = true

func _follow() -> void:
	if cam == null or car == null:
		return
	var b: Basis = car.global_transform.basis
	var back: Vector3 = b.z * 8.0 + b.x * 7.0
	var p: Vector3 = car.global_transform.origin + back + Vector3(0, 3.6, 0)
	cam.global_transform = Transform(Basis(), p).looking_at(car.global_transform.origin + Vector3(0, 0.7, 0), Vector3.UP)

func _physics_process(delta: float) -> void:
	_follow()
	t += delta
	car._grace = 99.0
	car.controls_enabled = true
	car.brake_just_pressed = false
	car.throttle_input = 1.0
	car.brake_input = 0.0
	var fwd: float = -car.global_transform.basis.z.dot(car.linear_velocity)
	var right: float = car.global_transform.basis.x.dot(car.linear_velocity)
	var slip: float = atan2(right, max(fwd, 1.0))
	if phase == 0:
		car.steer_input = 0.0; car.handbrake_input = false
		if car.speed_kmh >= 105.0 or t > 20.0:
			phase = 1; t = 0.0; speed_start = car.speed_kmh; nitro_start = car.nitro.amount
	elif phase == 1:   # initiate
		car.steer_input = 1.0
		if mode == "handbrake":
			car.handbrake_input = t < 0.45
		else:
			car.handbrake_input = false
			car.brake_just_pressed = t < delta * 1.5
			car.brake_input = 1.0 if t < 0.2 else 0.0
		max_slip = max(max_slip, abs(slip))
		if t > 1.0:
			phase = 2; t = 0.0
	elif phase == 2:   # assisted hold, only steer held
		car.steer_input = 0.7; car.handbrake_input = false
		hold_slips.append(abs(slip))
		if t > 1.2 and not res.has("shot1"):
			res["shot1"] = true
			_shot("/tmp/drift_smoke.png")
			print("[rig] shot hold slip=%.1f deg speed=%.0f grip=%.2f" % [rad2deg(abs(slip)), car.speed_kmh, car.drift.grip_blend])
		if t > 2.5:
			speed_hold_end = car.speed_kmh; nitro_gain = car.nitro.amount - nitro_start
			res["held_drifting"] = car.drift.is_drifting
			phase = 3; t = 0.0
	elif phase == 3:   # release
		car.steer_input = 0.0; car.handbrake_input = false
		if exit_t < 0.0 and not car.drift.is_drifting:
			exit_t = t
		if t > 2.0:
			exit_slip_after = abs(slip)
			_finish()

func _shot(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(path)

func _finish() -> void:
	var avg: float = 0.0
	for s in hold_slips: avg += s
	avg /= max(1, hold_slips.size())
	var mn: float = 9.0; var mx: float = 0.0
	for s in hold_slips:
		mn = min(mn, s); mx = max(mx, s)
	print("[drift] mode=", mode, " entry speed ", stepify(speed_start, 0.1), " peak slip(init) ", stepify(rad2deg(max_slip), 0.1), " deg")
	print("[drift] hold slip avg ", stepify(rad2deg(avg), 0.1), " min ", stepify(rad2deg(mn), 0.1), " max ", stepify(rad2deg(mx), 0.1), " deg, still drifting at 3.5s: ", res.get("held_drifting"))
	print("[drift] speed after hold ", stepify(speed_hold_end, 0.1), " (", stepify(speed_hold_end / max(1.0, speed_start) * 100.0, 0.1), "%), nitro gained ", stepify(nitro_gain, 0.1))
	print("[drift] exit after release t=", stepify(exit_t, 0.01), " s, slip 2 s later ", stepify(rad2deg(exit_slip_after), 0.1), " deg, final heading speed ", stepify(car.speed_kmh, 0.1))
	var ok: bool = rad2deg(max_slip) > 12.0 and avg > deg2rad(12.0) and avg < deg2rad(50.0) and bool(res.get("held_drifting")) and speed_hold_end > speed_start * 0.45 and nitro_gain > 5.0 and exit_t >= 0.0 and exit_t < 1.2 and exit_slip_after < deg2rad(8.0)
	print("[drift] RESULT ", "PASS" if ok else "FAIL")
	_shot("/tmp/drift_end.png")
	get_tree().quit()
func ground_y() -> float:
	return world.get_child(0).translation.y
