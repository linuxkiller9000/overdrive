extends Node
# Dev only. Prints the baked length of each track's RacingLine curve, so we know how many
# distinct track SHAPES exist behind the 51 track .tres files.
#
# Run as a scene, not with --script: in --script mode the autoloads are not registered and
# Game.selected_track_path is unreachable, which makes every neon builder skip its build
# (NeonDistrictBuilder._superseded_by_selection) and report no racing line.

func _ready():
	var d := Directory.new()
	if d.open("res://data/tracks") != OK:
		print("cannot open data/tracks")
		get_tree().quit()
		return
	var names: Array = []
	d.list_dir_begin(true, true)
	var n: String = d.get_next()
	while n != "":
		if n.ends_with(".tres"):
			names.append(n)
		n = d.get_next()
	d.list_dir_end()
	names.sort()
	for nm in names:
		var td = load("res://data/tracks/" + str(nm))
		if td == null:
			print("%s | LOAD FAILED" % nm)
			continue
		var sp: String = str(td.track_scene_path)
		if sp == "" or not ResourceLoader.exists(sp):
			print("%s | no scene (%s)" % [nm, sp])
			continue
		var ps = load(sp)
		if ps == null:
			print("%s | scene load failed %s" % [nm, sp])
			continue
		# Tell the builders which track is selected, or the neon ones skip their whole build.
		Game.selected_track_path = "res://data/tracks/" + str(nm)
		var inst = ps.instance()
		get_tree().get_root().add_child(inst)
		# Builders may finish their build deferred, so give the frame a chance before reading.
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		var rp = inst.get_node_or_null("RacingLine")
		var L: float = -1.0
		var cps: int = 0
		if rp != null and rp.get("curve") != null:
			L = float(rp.get("curve").get_baked_length())
			cps = int(rp.get("curve").get_point_count())
		print("%s | %s | %.3f | pts %d" % [nm, sp.get_file(), L, cps])
		get_tree().get_root().remove_child(inst)
		inst.free()
	get_tree().quit()
