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

# --- benchmark mode (tools/bench_lowend.sh) --------------------------------
# --bench=<seconds> drops straight into a scripted race, samples every second,
# keeps a frame-time series, then writes user://benchmark.txt and quits.
# FPS from software rendering (llvmpipe) is informational only: the gate is
# draw calls, primitives and video memory, which do not depend on the rasteriser.
var bench_secs: float = 0.0
var bench_warmup: float = 4.0
var bench_out: String = "user://benchmark.txt"
var _bench_t: float = 0.0
var _bench_sample_t: float = 0.0
var _bench_frame_ms: Array = []
var _bench_draw: Array = []
var _bench_prim: Array = []
var _bench_vram: int = 0
var _bench_done: bool = false
var _bench_live: bool = false
var _bench_ready_usec: int = 0
var _bench_live_usec: int = 0
var _bench_last_usec: int = 0
var _bench_next_sample: float = 0.0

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
		elif arg.begins_with("--bench="):
			bench_secs = max(1.0, float(arg.split("=")[1]))
		elif arg.begins_with("--bench-warmup="):
			bench_warmup = max(0.0, float(arg.split("=")[1]))
		elif arg.begins_with("--bench-out="):
			bench_out = arg.split("=")[1]
		elif arg.begins_with("--track="):
			Game.selected_track_path = arg.split("=")[1]
	if bench_secs > 0.0:
		# Same workload every run: straight into a race with the bot driving.
		Game.is_auto_race_test = true
		drive = true
		_bench_ready_usec = OS.get_ticks_usec()
		print("[Bench] %.0fs after %.0fs warmup, writing %s" % [bench_secs, bench_warmup, bench_out])
	if out_dir == "" and bench_secs <= 0.0:
		set_process(false)
	elif out_dir != "":
		var d: Directory = Directory.new()
		d.make_dir_recursive(out_dir)
		print("[Playtest] capturing to ", out_dir)

func _process(delta: float) -> void:
	if bench_secs > 0.0:
		_bench_tick(delta)
	if out_dir != "":
		elapsed += delta
		if elapsed >= interval:
			elapsed = 0.0
			_capture()

func _bench_tick(_delta: float) -> void:
	if _bench_done:
		return
	var now: int = OS.get_ticks_usec()
	_bench_t = float(now - _bench_ready_usec) / 1000000.0
	if not _bench_live:
		# Wait for the first frame that actually submits geometry: the menu and
		# the scene swap draw nothing and would poison the frame-time series.
		if int(Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME)) <= 0:
			return
		_bench_live = true
		_bench_live_usec = now
		_bench_last_usec = now
		_bench_next_sample = bench_warmup
		print("[Bench] first rendered frame at %.1fs, warmup %.0fs" % [_bench_t, bench_warmup])
		return
	var t_since: float = float(now - _bench_live_usec) / 1000000.0
	if t_since < bench_warmup:
		_bench_last_usec = now
		return
	if _bench_frame_ms.empty():
		# Warmup just ended: restart the clock so the window is exactly bench_secs.
		_bench_live_usec = now
		_bench_last_usec = now
		_bench_next_sample = 0.0
		print("[Bench] window open")
	var t: float = float(now - _bench_live_usec) / 1000000.0
	if t >= bench_secs:
		_bench_finish()
		return
	_bench_frame_ms.append(float(now - _bench_last_usec) / 1000.0)
	_bench_last_usec = now
	if t >= _bench_next_sample:
		_bench_next_sample += 1.0
		var dc: int = int(Performance.get_monitor(Performance.RENDER_DRAW_CALLS_IN_FRAME))
		var pr: int = int(Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME))
		var vm: int = int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
		_bench_draw.append(dc)
		_bench_prim.append(pr)
		_bench_vram = max(_bench_vram, vm)
		print("[Bench] t=%5.1f fps=%3d draw=%4d verts=%8d vram=%6.1fMB" % [
			t, Engine.get_frames_per_second(), dc, pr, float(vm) / 1048576.0])

func _avg(a: Array) -> float:
	if a.empty():
		return 0.0
	var s: float = 0.0
	for v in a:
		s += float(v)
	return s / float(a.size())

func _maxv(a: Array) -> float:
	var m: float = 0.0
	for v in a:
		m = max(m, float(v))
	return m

func _bench_finish() -> void:
	_bench_done = true
	var n: int = _bench_frame_ms.size()
	var avg_fps: float = 0.0
	var low_fps: float = 0.0
	if n > 0:
		avg_fps = 1000.0 / max(0.001, _avg(_bench_frame_ms))
		var sorted_ms: Array = _bench_frame_ms.duplicate()
		sorted_ms.sort()
		var idx: int = int(clamp(float(n) * 0.99, 0.0, float(n - 1)))
		low_fps = 1000.0 / max(0.001, float(sorted_ms[idx]))
	var draw_avg: float = _avg(_bench_draw)
	var draw_max: float = _maxv(_bench_draw)
	var prim_avg: float = _avg(_bench_prim)
	var prim_max: float = _maxv(_bench_prim)
	var vram_mb: float = float(_bench_vram) / 1048576.0
	var adapter: String = VisualServer.get_video_adapter_name()
	print("[Bench] frames=%d avg_fps=%.1f one_percent_low=%.1f" % [n, avg_fps, low_fps])
	print("[Bench] draw_calls avg=%.0f max=%.0f | vertices avg=%.0f max=%.0f | vram_peak=%.1fMB | adapter=%s" % [
		draw_avg, draw_max, prim_avg, prim_max, vram_mb, adapter])
	var f := File.new()
	if f.open(bench_out, File.WRITE) == OK:
		f.store_line("OVERDRIVE benchmark")
		f.store_line("adapter=%s" % adapter)
		f.store_line("seconds=%d" % int(bench_secs))
		f.store_line("warmup=%d" % int(bench_warmup))
		f.store_line("frames=%d" % n)
		f.store_line("avg_fps=%.2f" % avg_fps)
		f.store_line("one_percent_low_fps=%.2f" % low_fps)
		f.store_line("draw_calls_avg=%.1f" % draw_avg)
		f.store_line("draw_calls_max=%.0f" % draw_max)
		f.store_line("vertices_avg=%.1f" % prim_avg)
		f.store_line("vertices_max=%.0f" % prim_max)
		f.store_line("vram_peak_mb=%.1f" % vram_mb)
		f.store_line("note=fps comes from software rendering and is not a performance claim")
		f.close()
		print("[Bench] wrote ", bench_out)
	else:
		print("[Bench] ERROR could not write ", bench_out)
	get_tree().quit(0)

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
