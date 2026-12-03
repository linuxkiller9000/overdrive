extends Node
# Walkthrough capture director (dev only). Lives as autoload "Walkthrough" so it
# SURVIVES SceneLoader.change_scene - when it was the main scene it freed itself
# on the first transition and capture died at frame 8. It rides the game's real
# flow: Boot auto-advances to MainMenu, every later segment switches via the real
# SceneLoader path, races run through the real Race.tscn.
# Activates ONLY with `-- --out=DIR` on the command line; on a normal launch it
# removes itself immediately.
#   overdrive.x86_64 --fixed-fps 30 -- --out=/tmp/walk [--only=race,split]
# Per segment it dumps <name>_f%05d.png at 1280x720 plus times_<name>.csv and
# audio_<name>.raw (chunked master-bus recording; chunk k = audio mixed while
# frame k rendered, because the dummy driver mixes in wall clock under
# --fixed-fps on llvmpipe). The assembler re-times chunk-per-frame to true 30fps.

var _out := "/tmp/walk"
var _active := false
var _started := false
var _frame := 0
var _seg := -1
var _seg_t := 0
var _segs: Array = []
var _race: Node = null
var _pc: Node = null
var _ai: Node = null
var _finished := false
var _img_w := 1280
var _img_h := 720
var _rec: AudioEffectRecord = null
var _rec_idx := -1
var _times: File = null
var _audio: File = null

func _ready() -> void:
	var only := ""
	var has_out := false
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
			has_out = true
		elif a.begins_with("--only="):
			only = a.substr(7)
	if not has_out:
		queue_free()
		return
	_active = true
	OS.window_size = Vector2(_img_w, _img_h)
	var d := Directory.new()
	d.make_dir_recursive(_out)
	# name, length in frames @30fps
	_segs = [
		["boot", 140],
		["menu", 90],
		["settings", 210],
		["garage", 330],
		["tracks", 120],
		["race", 900],
		["split", 480],
		["results", 150],
		# compressed stills-only segments (user asked for pictures, not video)
		["racestill", 260],
		["splitstill", 150],
		["resultsstill", 220],
		["careerstill", 70],
	]
	if only != "":
		var keep: Array = []
		for s in _segs:
			if s[0] in only.split(","):
				keep.append(s)
		_segs = keep
	if _segs.empty():
		print("[walk] no segments matched --only=", only)
		get_tree().quit()

func _process(_d: float) -> void:
	if not _active:
		return
	if not _started:
		# first idle frame: the main scene (Boot) exists now
		_started = true
		_next_seg()
		return
	if _seg >= _segs.size():
		return
	_tick(_segs[_seg][0])
	_flush_audio()
	_dump_frame()
	_frame += 1
	_seg_t += 1
	if _seg_t >= int(_segs[_seg][1]):
		_next_seg()

func _next_seg() -> void:
	if _seg >= 0:
		_close_audio_seg(_segs[_seg][0])
	_seg += 1
	_seg_t = 0
	if _seg >= _segs.size():
		print("[walk] done, frames=", _frame)
		get_tree().quit()
		return
	var name: String = _segs[_seg][0]
	print("SEG|", name, "|", _frame)
	_open_audio_seg(name)
	match name:
		"boot":
			pass  # ride the real boot: Boot.tscn fades in and auto-advances
		"menu":
			_go("res://ui/screens/MainMenu.tscn", "MainMenu")
		"settings":
			_go("res://ui/screens/SettingsScreen.tscn", "SettingsScreen")
		"garage":
			_go("res://ui/screens/Garage.tscn", "Garage")
		"tracks":
			_go("res://ui/screens/PreRace.tscn", "PreRace")
		"race":
			_start_race(1)
		"split":
			_start_race(2)
		"results":
			_start_race(1)
		"racestill":
			_start_race(1)
		"splitstill":
			_start_race(2)
		"resultsstill":
			_start_race(1)
		"careerstill":
			_go("res://ui/screens/CareerMap.tscn", "CareerMap")

func _go(path: String, hint: String) -> void:
	var cs: Node = get_tree().current_scene
	if cs != null and cs.filename == path:
		return  # already there (e.g. menu right after the natural boot)
	SceneLoader.change_scene(path)

func _tick(name: String) -> void:
	match name:
		"settings":
			if _seg_t == 80:
				SceneLoader.change_scene("res://ui/screens/ControllerSettings.tscn")
			elif _seg_t == 170:
				SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
		"garage":
			# cycle the six palette colours on the shown car through the real paint button path
			if _seg_t >= 60 and _seg_t % 40 == 0 and _seg_t < 300:
				var g: Node = get_tree().current_scene
				if g != null and g.has_method("_paint"):
					g._paint()
		"race":
			_race_tick(false)
		"split":
			_race_tick(true)
		"results":
			if _seg_t == 90:
				_finish_race()
		"racestill":
			_racestill_tick()
		"splitstill":
			_race_tick(true)
		"resultsstill":
			_race_tick(false)
			if _seg_t == 140:
				_finish_race()

# ---------------- race driving ----------------

func _start_race(players: int) -> void:
	_finished = false
	_pc = null
	Game.selected_event_path = "res://data/events/ch4_01.tres"
	if ResourceLoader.exists(Game.selected_event_path):
		var ev = load(Game.selected_event_path)
		if ev != null and str(ev.get("track_resource_path")) != "":
			Game.selected_track_path = str(ev.track_resource_path)
	Game.ensure_slots(players)
	Settings.quality_preset = Settings.PRESET_HIGH
	Settings.assist_mode = true
	SceneLoader.change_scene("res://race/Race.tscn")
	# NOTE: SceneLoader wipes for 0.25s before switching, so current_scene is still
	# the old scene here. _race resolves lazily in _resolve_race() on later frames.
	_race = null
	Input.action_press("accelerate")
	if players == 2:
		var k2 := InputEventKey.new()
		k2.scancode = KEY_I
		k2.pressed = true
		Input.parse_input_event(k2)

func _resolve_race() -> bool:
	if _race != null and is_instance_valid(_race):
		return true
	var cs: Node = get_tree().current_scene
	if cs != null and cs.filename == "res://race/Race.tscn":
		_race = cs
		return true
	return false

func _race_tick(is_split: bool) -> void:
	if not _resolve_race():
		return
	if _seg_t >= 30 and _pc == null:
		_pc = _race.get("player_car")
		if _pc != null:
			# hand the visible car to the racing-line AI so the lap is real driving,
			# llvmpipe renders too few frames for scripted steering to hold a line
			_pc.set("is_player", false)
			_pc.set_paint_color(Color("#D4AF37"))
			var ai = AIDriver.new()
			ai.setup(_pc, _race.track.racing_path.curve, 1, 0.0)
			_race.add_child(ai)
			print("[walk] player car handed to AI: ", _pc != null)
	if is_split:
		if _seg_t == 440:
			_finish_race()
		return
	if _seg_t == 240:
		Input.action_press("nitro")
	elif _seg_t == 285:
		Input.action_release("nitro")
	elif _seg_t == 300 and _pc != null:
		print("[walk] boost granted: ", _pc.inventory.add_powerup("boost"))
	elif _seg_t == 320 and _pc != null:
		_pc.fire_active_powerup(true)
	elif _seg_t == 430 and _pc != null:
		print("[walk] shield granted: ", _pc.inventory.add_powerup("shield"))
	elif _seg_t == 450 and _pc != null:
		_pc.fire_active_powerup(true)
	elif _seg_t == 560 and _pc != null:
		_pc.inventory.health = 55.0
		_pc.update_damage_visual()
		print("[walk] repair granted: ", _pc.inventory.add_powerup("repair"))
	elif _seg_t == 580 and _pc != null:
		_pc.fire_active_powerup(true)
	elif _seg_t == 880:
		_finish_race()

# compressed power-up timeline for stills, all after the ~3.5s countdown (GO ~f105)
func _racestill_tick() -> void:
	if not _resolve_race():
		return
	if _seg_t >= 25 and _pc == null:
		_pc = _race.get("player_car")
		if _pc != null:
			_pc.set("is_player", false)
			_pc.set_paint_color(Color("#D4AF37"))
			_ai = AIDriver.new()
			_ai.setup(_pc, _race.track.racing_path.curve, 1, 0.0)
			_race.add_child(_ai)
			print("[walk] stills: AI driving: ", _pc != null)
	if _seg_t == 120:
		Input.action_press("nitro")
	elif _seg_t == 150:
		Input.action_release("nitro")
	# power-up chip stills: the AIDriver fires held power-ups on its own (and a
	# mid-pack boost crash at ~f170 ruined v1), so detach the AI for a few
	# frames, grant while nothing can consume, capture, then erase + reattach.
	if _pc != null and _pc.inventory != null and _ai != null:
		if _seg_t == 158 or _seg_t == 182 or _seg_t == 216:
			if _ai.is_inside_tree():
				_race.remove_child(_ai)
		elif _seg_t == 159 and not ("boost" in _pc.inventory.slots):
			_pc.inventory.add_powerup("boost")
		elif _seg_t == 164:
			_pc.inventory.slots.erase("boost")   # never fired: no mid-pack crash
			if not _ai.is_inside_tree():
				_race.add_child(_ai)
		elif _seg_t == 183 and not ("shield" in _pc.inventory.slots):
			_pc.inventory.add_powerup("shield")
		elif _seg_t == 188:
			if not _ai.is_inside_tree():
				_race.add_child(_ai)   # shield stays: hp is full, AI won't fire it
		elif _seg_t == 200 and "shield" in _pc.inventory.slots:
			_pc.inventory.active_index = _pc.inventory.slots.find("shield")
			_pc.fire_active_powerup(true)   # shield bubble on camera
		elif _seg_t == 210:
			_pc.inventory.health = 55.0
			_pc.update_damage_visual()
		elif _seg_t == 217 and not ("repair" in _pc.inventory.slots):
			_pc.inventory.add_powerup("repair")
		elif _seg_t == 220:
			if not _ai.is_inside_tree():
				_race.add_child(_ai)   # hp 55 < 65%: AI fires repair on camera

func _finish_race() -> void:
	if _finished:
		return
	_finished = true
	Input.action_release("accelerate")
	_resolve_race()
	var rm: Node = _find_with_method(_race, "_finish_race") if _race != null and is_instance_valid(_race) else null
	if rm != null:
		rm._finish_race()
		print("[walk] race finished via race manager")
	else:
		print("[walk] WARN: no race manager found, jumping to results")
		SceneLoader.change_scene("res://ui/screens/Results.tscn")
	_race = null  # freed by the scene change; do not queue_free it

func _find_with_method(n: Node, m: String) -> Node:
	if n.has_method(m):
		return n
	for c in n.get_children():
		var r: Node = _find_with_method(c, m)
		if r != null:
			return r
	return null

# ---------------- audio capture ----------------

func _open_audio_seg(name: String) -> void:
	_times = File.new()
	if _times.open("%s/times_%s.csv" % [_out, name], File.WRITE) != OK:
		_times = null
		print("[walk] WARN: times file open failed for ", name)
	_audio = File.new()
	if _audio.open("%s/audio_%s.raw" % [_out, name], File.WRITE) != OK:
		_audio = null
		print("[walk] WARN: audio file open failed for ", name)
	_swap_recorder()

func _close_audio_seg(name: String) -> void:
	_flush_audio()
	if _rec_idx >= 0:
		AudioServer.remove_bus_effect(0, _rec_idx)
		_rec = null
		_rec_idx = -1
	if _times != null:
		_times.close()
		_times = null
	if _audio != null:
		_audio.close()
		_audio = null
	print("[walk] audio seg closed: ", name)

func _swap_recorder() -> void:
	if _rec_idx >= 0:
		AudioServer.remove_bus_effect(0, _rec_idx)
	_rec = AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, _rec)
	_rec_idx = AudioServer.get_bus_effect_count(0) - 1
	_rec.set_recording_active(true)

func _flush_audio() -> void:
	if _rec == null:
		return
	_rec.set_recording_active(false)
	var s: AudioStreamSample = _rec.get_recording()
	var samples := 0
	if s != null:
		samples = s.data.size() / 4
		if _audio != null and samples > 0:
			_audio.store_buffer(s.data)
	if _times != null:
		_times.store_line("%d,%d,%d" % [_seg_t, OS.get_ticks_usec(), samples])
	_swap_recorder()

# ---------------- frame dump ----------------

func _dump_frame() -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png("%s/%s_f%05d.png" % [_out, _segs[_seg][0], _seg_t])
