extends Node
# Dev tool: dump each track's racing line (x,z pairs) to data/track_lines/<id>.json
# so UI screens can draw a map preview without instancing a whole track scene.

func _ready() -> void:
	var dir := Directory.new()
	if dir.open("res://data/tracks") != OK:
		print("[lines] no data/tracks"); get_tree().quit(1); return
	dir.list_dir_begin(true, true)
	var names: Array = []
	var entry: String = dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".tres"):
			names.append(entry)
		entry = dir.get_next()
	names.sort()
	dir.make_dir_recursive("res://data/track_lines")
	var made: int = 0
	for file_name in names:
		var td = load("res://data/tracks/" + file_name)
		if td == null:
			continue
		var id: String = str(td.get("id"))
		var scene_path: String = str(td.get("track_scene_path"))
		if scene_path == "" or not ResourceLoader.exists(scene_path):
			continue
		Game.selected_track_path = "res://data/tracks/" + file_name
		var scene: PackedScene = load(scene_path)
		if scene == null:
			continue
		var node: Spatial = scene.instance()
		add_child(node)
		var path_node = node.get("racing_path")
		if path_node != null:
			var curve: Curve3D = path_node.curve
			var pts: Array = []
			for i in range(curve.get_point_count()):
				var p: Vector3 = curve.get_point_position(i)
				pts.append([stepify(p.x, 0.01), stepify(p.z, 0.01)])
			if pts.size() >= 3:
				var f: File = File.new()
				if f.open("res://data/track_lines/%s.json" % id, File.WRITE) == OK:
					f.store_string(JSON.print({"id": id, "points": pts}))
					f.close()
					made += 1
		node.queue_free()
	print("[lines] wrote ", made, " racing lines")
	get_tree().quit(0)
