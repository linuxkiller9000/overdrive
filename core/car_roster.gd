class_name CarRoster
extends Reference
# One roster for the whole game.
#
# The real cars live in folder form: cars_generic/<id>/<id>.tres plus <id>.glb,
# and optionally cars_branded/<id>/<id>.tres. The race grid, the garage and the
# career all read this list, so the garage can never show a different car from
# the one on the grid. data/cars keeps the older hand-written CarData resources
# and is used as a physics fallback only.

const ROOTS := ["res://cars_generic", "res://cars_branded"]

static func paths() -> Array:
	var out: Array = []
	for root in ROOTS:
		var d := Directory.new()
		if d.open(root) != OK:
			continue
		d.list_dir_begin(true, true)
		var n: String = d.get_next()
		while n != "":
			if d.current_is_dir():
				var tres: String = root + "/" + n + "/" + n + ".tres"
				if ResourceLoader.exists(tres):
					out.append(tres)
			n = d.get_next()
		d.list_dir_end()
	out.sort()
	return out

static func all() -> Array:
	var out: Array = []
	for p in paths():
		var cd: CarData = load(p) as CarData
		if cd != null:
			out.append(cd)
	return out

static func count() -> int:
	return paths().size()

static func find_by_id(id: String) -> CarData:
	for cd in all():
		if cd.id == id:
			return cd
	return null

# Model scene for the showroom. Prefers the rich tier when it exists.
static func model_scene(cd: CarData, rich: bool = true) -> PackedScene:
	if cd == null:
		return null
	var candidates: Array = []
	if rich:
		candidates.append(cd.model_path_hi)
	candidates.append(cd.model_path)
	for p in candidates:
		if p != "" and ResourceLoader.exists(p):
			return load(p) as PackedScene
	return null
