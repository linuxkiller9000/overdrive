extends Node
# Dev rig: the player's actual chase view of one track, for judging how the world looks.
# Usage: godot --path . dev/track_view.tscn -- --track=res://data/tracks/coastal_sunset_a.tres --out=/tmp/v_coastal
var _n: int = 0
var _track: String = "res://data/tracks/coastal_sunset_a.tres"
var _out: String = "/tmp/track_view"
var _frame: int = 240
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		if a.begins_with("--out="):
			_out = a.substr(6)
	var td = load(_track)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	print("[view] track=%s scene=%s" % [_track, str(td.track_scene_path) if td != null else "?"])
	add_child((load("res://race/Race.tscn") as PackedScene).instance())
func _clear_aniso(n: Node) -> void:
	# render-harness only: software GL emulates anisotropic filtering at 3 to 10x frame cost,
	# so OVERDRIVE_NOANISO=1 clears it on every albedo texture for our own renders.
	# dev/ is not in the shipped pak, the game never reads this variable.
	if n is MeshInstance:
		var mi: MeshInstance = n
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for k in range(mi.mesh.get_surface_count()):
				mats.append(mi.mesh.surface_get_material(k))
		for m in mats:
			if m is SpatialMaterial and m.albedo_texture != null:
				m.albedo_texture.flags = m.albedo_texture.flags & ~8
	for c in n.get_children():
		_clear_aniso(c)
func _process(_d: float) -> void:
	_n += 1
	if _n == 2 and OS.get_environment("OVERDRIVE_NOANISO") != "":
		_clear_aniso(self)
	if _n == _frame:
		var img: Image = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_out + ".png")
		print("[view] saved " + _out + ".png")
		get_tree().quit()
