extends Node
func _ready() -> void:
	var cars: Array = ["res://data/cars/vortex_rs.tres", "res://cars_branded/aventador/aventador.tres"]
	var dir := Directory.new()
	dir.open("res://data/events")
	dir.list_dir_begin(true, true)
	var f: String = dir.get_next()
	var recs: Array = []
	while f != "":
		if f.ends_with(".tres"):
			var ev = load("res://data/events/" + f)
			recs.append([f.get_basename(), int(ev.recommended_rank)])
		f = dir.get_next()
	recs.sort_custom(self, "_byrank")
	print("[econ] events=%d min_rec=%d max_rec=%d" % [recs.size(), int(recs[0][1]), int(recs[recs.size() - 1][1])])
	for c in cars:
		var cd = load(c)
		Game.selected_car_path = c
		var mults: Dictionary = {}
		for r in recs:
			var m: float = Progression.underdog_multiplier(str(r[0]))
			mults[str(m)] = int(mults.get(str(m), 0)) + 1
		print("[econ] %s rank=%d mults=%s" % [str(cd.id), Progression.get_effective_rank(cd), str(mults)])
	get_tree().quit()
func _byrank(a, b) -> bool:
	return int(a[1]) < int(b[1])
