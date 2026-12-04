extends SceneTree
# Packs exactly the files listed in the file given as the first argument into a
# .pck. Used by tools/make_patch.py: a release patch has to contain only the
# changed scripts, scenes and data, and Godot's export presets always drag the
# whole project in.
#
#   godot --path . -s tools/make_patch.gd -- <list.txt> <out.pck>

func _init() -> void:
	var args: Array = OS.get_cmdline_args()
	if args.size() < 2:
		printerr("usage: make_patch.gd <list.txt> <out.pck>")
		quit(2)
		return
	var list_path: String = args[args.size() - 2]
	var out_path: String = args[args.size() - 1]
	var f: File = File.new()
	if f.open(list_path, File.READ) != OK:
		printerr("cannot read " + list_path)
		quit(2)
		return
	var files: Array = []
	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line != "":
			files.append(line)
	f.close()
	if files.empty():
		printerr("empty file list")
		quit(2)
		return
	var pck: PCKPacker = PCKPacker.new()
	var err: int = pck.pck_start(out_path, 32)
	if err != OK:
		printerr("pck_start failed: %d" % err)
		quit(2)
		return
	var added: int = 0
	for path in files:
		var src: String = "res://" + path
		if not File.new().file_exists(src) and not File.new().file_exists(path):
			printerr("missing source: " + src)
			quit(3)
			return
		var e: int = pck.add_file(src, src)
		if e != OK:
			printerr("add_file failed for %s: %d" % [src, e])
			quit(3)
			return
		added += 1
	err = pck.flush()
	if err != OK:
		printerr("flush failed: %d" % err)
		quit(3)
		return
	print("[make_patch] wrote %s with %d files" % [out_path, added])
	quit(0)
