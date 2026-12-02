extends Node
# Dev harness: captures screenshots and logs scene/fps while a scripted playthrough runs.
# Only active when --shots=<dir> is passed on the command line.

var out_dir: String = ""
var interval: float = 2.0
var elapsed: float = 0.0
var index: int = 0
var no_post: bool = false
var drive: bool = false
var _drive_log_t: float = 0.0
var _post_removed: bool = false

func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shots="):
			out_dir = arg.split("=")[1]
		elif arg == "--no-post":
			no_post = true
		elif arg == "--drive":
			drive = true
		elif arg.begins_with("--timescale="):
			Engine.time_scale = float(arg.split("=")[1])
	if out_dir == "":
		set_process(false)
	else:
		var d: Directory = Directory.new()
		d.make_dir_recursive(out_dir)
		print("[Playtest] capturing to ", out_dir)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= interval:
		elapsed = 0.0
		_capture()

var _stuck_t: float = 0.0
var _respawns: int = 0

func _physics_process(delta: float) -> void:
	if not drive:
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var car = scene.get("player_car")
	if car == null or not is_instance_valid(car):
		return
	var track: Node = scene.get_node_or_null("NeonDistrict")
	if track == null:
		return
	var curve: Curve3D = track.racing_path.curve
	var pos: Vector3 = car.global_transform.origin
	var length: float = curve.get_baked_length()
	var off: float = curve.get_closest_offset(pos)
	var ahead: Vector3 = curve.interpolate_baked(fmod(off + 10.0 + car.speed_kmh * 0.25, length))
	var to_target: Vector3 = (ahead - pos).normalized()
	var fwd: Vector3 = -car.global_transform.basis.z
	var side: float = fwd.cross(to_target).dot(Vector3.UP)
	var smax: float = clamp(70.0 / max(car.speed_kmh, 1.0), 0.2, 1.0)
	var steer: float = clamp(-side * 1.6, -smax, smax)
	var p0: Vector3 = curve.interpolate_baked(fmod(off + 10.0, length))
	var p1: Vector3 = curve.interpolate_baked(fmod(off + 40.0, length))
	var p2: Vector3 = curve.interpolate_baked(fmod(off + 80.0, length))
	var d1: Vector3 = (p1 - p0); d1.y = 0
	var d2: Vector3 = (p2 - p1); d2.y = 0
	var bend: float = d1.normalized().angle_to(d2.normalized()) if d1.length() > 0.1 and d2.length() > 0.1 else 0.0
	var target_kmh: float = clamp(190.0 - bend * 190.0, 55.0, 190.0)
	if car.speed_kmh > target_kmh:
		Input.action_release("accelerate")
		Input.action_press("brake", 1.0)
	else:
		Input.action_release("brake")
		Input.action_press("accelerate", 1.0)
	if steer > 0.08:
		Input.action_press("steer_right", clamp(steer, 0.0, 1.0))
		Input.action_release("steer_left")
	elif steer < -0.08:
		Input.action_press("steer_left", clamp(-steer, 0.0, 1.0))
		Input.action_release("steer_right")
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
	if car.speed_kmh < 3.0:
		_stuck_t += delta
		if _stuck_t > 4.0:
			_stuck_t = 0.0
			_respawns += 1
			print("[Drive] STUCK respawn #%d at off=%.0f" % [_respawns, off])
			print("[Drive]   ctl=", car.controls_enabled, " thr=", car.throttle_input, " brk=", car.brake_input)
			print("[Drive]   lv=", car.linear_velocity, " sleeping=", car.sleeping, " elim=", car.eliminated)
			var gs: String = ""
			for w in car.wheels:
				gs += str(w.is_grounded) + " "
			print("[Drive]   grounded=", gs, " y=", car.global_transform.origin.y, " nitro=", car.nitro.state)
			for c in car.get_parent().get_children():
				if c != car and ("race_progress" in c):
					var dd: float = c.global_transform.origin.distance_to(car.global_transform.origin)
					if dd < 25.0:
						print("[Drive]   near car ", c.racer_name, " d=", dd, " kmh=", c.speed_kmh, " wrecked=", c.is_wrecked, " hull=", c.inventory.health)
			car.safe_respawn()
	else:
		_stuck_t = 0.0
	_drive_log_t += delta
	if _drive_log_t >= 2.0:
		_drive_log_t = 0.0
		var cam: Camera = get_viewport().get_camera()
		var cam_up: float = cam.global_transform.basis.y.y if cam != null else 0.0
		var cam_fwd_y: float = cam.global_transform.basis.z.y if cam != null else 0.0
		print("[Drive] hull=%.0f wr=%s ds=%s grd=%.1f" % [car.inventory.health, str(car.is_wrecked), str(car._destroyed), car._grace])
		print("[Drive] kmh=%.0f off=%.0f/%.0f lap=%d car_up=%.2f cam_up=%.2f cam_fwd_y=%.2f pos=%s" % [car.speed_kmh, off, length, car.current_lap, car.global_transform.basis.y.y, cam_up, cam_fwd_y, str(pos)])

func _diag() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var meshes: int = 0
	var stack: Array = [scene]
	while not stack.empty():
		var n = stack.pop_back()
		if n is MeshInstance:
			meshes += 1
		for c in n.get_children():
			stack.append(c)
	var cam: Camera = get_viewport().get_camera()
	var cam_pos: String = "none"
	if cam != null:
		cam_pos = str(cam.global_transform.origin)
	print("[Diag] meshes=%d camera=%s children=%d" % [meshes, cam_pos, scene.get_child_count()])

func _capture() -> void:
	yield(VisualServer, "frame_post_draw")
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	index += 1
	var path: String = out_dir + "/shot_%03d.png" % index
	var err: int = img.save_png(path)
	var scene_path: String = "?"
	if get_tree().current_scene != null:
		scene_path = get_tree().current_scene.filename
	var car = get_tree().current_scene.get("player_car") if get_tree().current_scene != null else null
	var car_info: String = ""
	if car != null and is_instance_valid(car):
		car_info = " speed=%.0f lap=%d pos=%d/%d" % [car.speed_kmh, car.current_lap, int(car.race_progress * 0) + 0, 0]
	print("[Playtest] %s scene=%s fps=%d err=%d%s" % [path, scene_path, Engine.get_frames_per_second(), err, car_info])
	_diag()
	if no_post and not _post_removed and get_tree().current_scene != null:
		var pp: Node = get_tree().current_scene.get_node_or_null("PostProcess")
		if pp != null:
			pp.queue_free()
			_post_removed = true
			print("[Playtest] post-process disabled")
