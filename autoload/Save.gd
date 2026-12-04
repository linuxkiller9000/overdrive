extends Node

const CURRENT_VERSION: int = 3
const SAVE_PATH: String = "user://save.json"
const BACKUP_PATH: String = "user://save.bak"

var data: Dictionary = {}

func _ready() -> void:
	data = create_default_data()
	load_game()

static func create_default_data() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"credits": 5000,
		"xp": 0,
		"level": 1,
		"selected_car": "vortex_rs",
		"car_paint": "#D4AF37",
		"unlocked_cars": ["stratos_gt", "vortex_rs"],
		"blueprints": {"cobalt_zx": 4, "lynx_coupe": 2, "mirage_v6": 0, "talon_r": 0, "zenith_gt3": 0},
		"upgrades": {},
		"customization": {},
		"best_times": {},
		"career_stars": {},
		"fans": 0
	}

static func migrate_data(raw: Dictionary) -> Dictionary:
	var out: Dictionary = create_default_data()
	for k in raw.keys():
		out[k] = raw[k]
	var ver: int = int(raw.get("version", 0))
	if ver < 1:
		if not out.has("unlocked_cars") or not (out["unlocked_cars"] is Array):
			out["unlocked_cars"] = ["stratos_gt", "vortex_rs"]
		if int(out.get("credits", 0)) < 0:
			out["credits"] = 0
	if ver < 2:
		if not out.has("car_paint"):
			out["car_paint"] = "#D4AF37"
		if not out.has("career_stars") or not (out["career_stars"] is Dictionary):
			out["career_stars"] = {}
	if ver < 3:
		if not out.has("blueprints") or not (out["blueprints"] is Dictionary):
			out["blueprints"] = {}
		if not out.has("upgrades") or not (out["upgrades"] is Dictionary):
			out["upgrades"] = {}
		if not out.has("customization") or not (out["customization"] is Dictionary):
			out["customization"] = {}
	# The paint palette is six colours (gold, black, white, red, orange, blue). Older builds
	# defaulted to a cyan that is not in it, so a saved paint outside the palette falls back
	# to gold rather than carrying a colour the game no longer has.
	# Keep this list identical to PALETTE in ui/components/customize_panel.gd (the swatches the
	# player can pick); c81e1e and f2a33a are the older red and orange, still accepted.
	var palette: Array = ["d4af37", "14161a", "f2f2f2", "d42a1e", "e8761a", "1e5ac8", "c81e1e", "f2a33a"]
	var hex: String = str(out.get("car_paint", "")).replace("#", "").to_lower()
	if not palette.has(hex):
		out["car_paint"] = "#D4AF37"
	out["version"] = CURRENT_VERSION
	return out

func save_game(path: String = SAVE_PATH, backup_path: String = BACKUP_PATH) -> int:
	data["version"] = CURRENT_VERSION
	var text: String = JSON.print(data, "  ")
	var tmp_path: String = path + ".tmp"
	var tf: File = File.new()
	var err: int = tf.open(tmp_path, File.WRITE)
	if err != OK:
		return err
	tf.store_string(text)
	tf.close()
	# the new file must read back as a real save before it replaces anything
	if _try_read_json(tmp_path).empty():
		return ERR_FILE_CORRUPT
	var dir: Directory = Directory.new()
	# the backup is the last save that parsed: a half-written current file never overwrites it
	if dir.file_exists(path) and not _try_read_json(path).empty():
		dir.copy(path, backup_path)
	if dir.file_exists(path):
		dir.remove(path)
	err = dir.rename(tmp_path, path)
	if err != OK:
		# could not move it: write straight to the real path rather than lose the save
		var f: File = File.new()
		err = f.open(path, File.WRITE)
		if err != OK:
			return err
		f.store_string(text)
		f.close()
	return OK

func load_game(path: String = SAVE_PATH, backup_path: String = BACKUP_PATH) -> int:
	var loaded: Dictionary = _try_read_json(path)
	if loaded.empty():
		var dir: Directory = Directory.new()
		# an unreadable save is kept aside, never overwritten silently
		if dir.file_exists(path):
			dir.copy(path, path + ".corrupt")
		# a finished temp file is newer than the backup (crash between remove and rename)
		loaded = _try_read_json(path + ".tmp")
		if loaded.empty():
			loaded = _try_read_json(backup_path)
		if loaded.empty():
			data = create_default_data()
			return ERR_FILE_NOT_FOUND
	data = migrate_data(loaded)
	return OK

func _try_read_json(path: String) -> Dictionary:
	var f: File = File.new()
	if not f.file_exists(path):
		return {}
	if f.open(path, File.READ) != OK:
		return {}
	var text: String = f.get_as_text()
	f.close()
	var parsed: JSONParseResult = JSON.parse(text)
	if parsed.error == OK and parsed.result is Dictionary:
		return parsed.result
	return {}
