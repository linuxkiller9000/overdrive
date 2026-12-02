# Parse check: loads every .gd under res:// and reports scripts that fail to load
# or cannot be instanced. Skips vendored addons and build output.
# Run: godot --headless -s tests/check_scripts.gd --path .
extends SceneTree

const SKIP := ["addons", "build", "dist", ".import", ".git", "bin"]

func _init() -> void:
	var found := 0
	var fails := 0
	var failed: Array = []
	var stack: Array = ["res://"]
	while not stack.empty():
		var path: String = stack.pop_back()
		var d := Directory.new()
		if d.open(path) != OK:
			continue
		d.list_dir_begin(true, true)
		var f := d.get_next()
		while f != "":
			var full: String = path.plus_file(f)
			if d.current_is_dir():
				if not SKIP.has(f):
					stack.append(full)
			elif f.ends_with(".gd"):
				found += 1
				var script = load(full)
				if script == null or not script.can_instance():
					fails += 1
					failed.append(full)
			f = d.get_next()
		d.list_dir_end()
	print("[CheckScripts] scripts found: %d parse failures: %d" % [found, fails])
	for p in failed:
		print("[CheckScripts] FAIL: ", p)
	quit(1 if fails > 0 else 0)
