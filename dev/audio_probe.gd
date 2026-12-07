extends Node
# Dev probe: runs the real race and reports what the audio system is actually
# doing (buses, stream, player kind, playing flag). Never shipped.
var _race: Node = null
var _frame: int = 0

func _ready() -> void:
	_race = (load("res://race/Race.tscn") as PackedScene).instance()
	add_child(_race)

func _physics_process(_dt: float) -> void:
	_frame += 1
	if _frame != 150:
		return
	print("[Audio] driver=", AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else "?")
	print("[Audio] buses=", AudioServer.bus_count, " names=", _bus_names())
	for i in range(AudioServer.bus_count):
		print("[Audio]   bus %d %s vol=%.2f dB muted=%s" % [i, AudioServer.get_bus_name(i), AudioServer.get_bus_volume_db(i), str(AudioServer.is_bus_mute(i))])
	var cars: Array = []
	_collect(_race, cars)
	print("[Audio] vehicles found: ", cars.size())
	for v in cars:
		if v.has_method("audio_state"):
			var va = v.get("audio")
			print("[Audio] car '%s' player_owned=%s state=%s" % [str(v.name), str(v.get("is_player")), v.audio_state()])
			if va != null:
				for c in va.get_children():
					if c is AudioStreamPlayer or c is AudioStreamPlayer3D:
						var st = c.stream
						print("[Audio]   %s bus=%s vol=%.1f playing=%s stream=%s len=%.2f unit=%s" % [
							c.name, c.bus, c.volume_db, str(c.playing),
							"null" if st == null else st.resource_path.get_file(),
							0.0 if st == null else st.get_length(),
							"2D" if c is AudioStreamPlayer else "3D"])
	var music: Node = get_node_or_null("/root/Audio")
	if music != null and music.has_method("now_playing"):
		print("[Audio] music now_playing=", music.now_playing())
	get_tree().quit()

func _bus_names() -> String:
	var out: Array = []
	for i in range(AudioServer.bus_count):
		out.append(AudioServer.get_bus_name(i))
	return str(out)

func _collect(n: Node, out: Array) -> void:
	if n.has_method("audio_state"):
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
