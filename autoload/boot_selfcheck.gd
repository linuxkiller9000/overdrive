extends Reference
# Run only by tools/publish_gate.sh (it creates user://gate_run first). Loads every script
# and scene the game ships, from the mounted pak over the base build, and writes the verdict
# to user://gate_result.json. Never runs for a player.

static func run() -> void:
	var fails: Array = []
	var n_scripts: int = 0
	var n_scenes: int = 0
	var n_tex: int = 0
	var n_mip: int = 0
	var stack: Array = ["res://"]
	while not stack.empty():
		var dir_path: String = stack.pop_back()
		var d: Directory = Directory.new()
		if d.open(dir_path) != OK:
			continue
		d.list_dir_begin(true, true)
		while true:
			var f: String = d.get_next()
			if f == "":
				break
			var full: String = dir_path + f
			if d.current_is_dir():
				if f in ["dev", "tools", "tests", "addons", "build", ".git", ".import"]:
					continue
				stack.append(full + "/")
				continue
			if f.ends_with(".gd"):
				n_scripts += 1
				var s = load(full)
				if s == null or not (s is GDScript) or not s.can_instance():
					fails.append(full)
			elif f.ends_with(".png.import") or f.ends_with(".jpg.import"):
				# an export keeps only the .import remap and the converted texture, not the png
				n_tex += 1
				full = full.substr(0, full.length() - 7)
				var tx = load(full)
				if tx == null or not (tx is Texture):
					fails.append(full)
				elif (tx.get_flags() & Texture.FLAG_MIPMAPS) != 0:
					# a mipmapped texture must really carry its mip chain (not garbage data)
					var im: Image = tx.get_data()
					if im == null or not im.has_mipmaps() or im.get_data().size() < 4:
						fails.append(full + " (mipmaps missing)")
					else:
						n_mip += 1
			elif f.ends_with(".tscn"):
				n_scenes += 1
				var ps = load(full)
				if ps == null or not (ps is PackedScene) or not ps.can_instance():
					fails.append(full)
		d.list_dir_end()
	var mounted: String = ""
	var upd = Engine.get_main_loop().root.get_node_or_null("Updater")
	if upd != null:
		mounted = str(upd.get("installed_file"))
	var out: File = File.new()
	if out.open("user://gate_result.json", File.WRITE) == OK:
		out.store_string(to_json({"mounted": mounted, "scripts": n_scripts, "scenes": n_scenes, "textures": n_tex, "mipmapped": n_mip, "fails": fails}))
		out.close()
