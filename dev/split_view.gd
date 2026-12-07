extends Node
# Dev rig (untracked): the real race in split screen, captured at one frame.
# Usage: godot --path . dev/split_view.tscn -- --track=res://data/tracks/X.tres --players=4 --frame=240 --out=/tmp/x
var _n: int = 0
var _track: String = "res://data/tracks/coastal_sunset_a_neon.tres"
var _out: String = "/tmp/split_view"
var _frame: int = 240

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frame="):
			_frame = int(a.substr(8))
		if a.begins_with("--out="):
			_out = a.substr(6)
	Game.selected_track_path = _track
	Game.quick_laps = 2
	add_child((load("res://race/Race.tscn") as PackedScene).instance())

func _clear_aniso(n: Node) -> void:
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
		print("[split_view] saved ", _out, ".png")
		get_tree().quit()
