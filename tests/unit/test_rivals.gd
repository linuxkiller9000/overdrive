extends "res://addons/gut/test.gd"
# Rivals: every duel event names a real rival, and that rival drives a car that
# exists in the roster in one of the six palette colours.

const PALETTE := ["#D4AF37", "#14161A", "#F2F2F2", "#C81E1E", "#F2A33A", "#1E5AC8"]

func _roster_ids() -> Array:
	var ids: Array = []
	var d := Directory.new()
	d.open("res://core/car_roster.gd")
	var roster = load("res://core/car_roster.gd")
	for cd in roster.all():
		ids.append(str(cd.id))
	return ids

func test_rival_resources_load_and_use_real_cars() -> void:
	var ids: Array = _roster_ids()
	assert_gt(float(ids.size()), 0.0, "roster has cars")
	var d := Directory.new()
	assert_eq(d.open("res://data/rivals"), OK, "data/rivals opens")
	d.list_dir_begin(true, true)
	var f: String = d.get_next()
	var seen: int = 0
	while f != "":
		if f.ends_with(".tres"):
			var r = load("res://data/rivals/" + f)
			assert_not_null(r, "%s loads" % f)
			if r != null:
				seen += 1
				assert_true(ids.has(str(r.car_id)), "%s drives a roster car" % r.id)
				assert_true(PALETTE.has(str(r.paint_hex)), "%s uses a palette colour" % r.id)
				assert_true(str(r.display_name) != "", "%s has a name" % r.id)
		f = d.get_next()
	d.list_dir_end()
	assert_gt(float(seen), 0.0, "at least one rival exists")

func test_duel_events_point_at_their_rival() -> void:
	var d := Directory.new()
	d.open("res://data/events")
	d.list_dir_begin(true, true)
	var f: String = d.get_next()
	var duels: int = 0
	while f != "":
		if f.ends_with(".tres"):
			var e = load("res://data/events/" + f)
			if e != null and str(e.mode) == "Duel":
				duels += 1
				assert_true(str(e.rival_id) != "", "%s names a rival" % e.id)
				assert_true(ResourceLoader.exists("res://data/rivals/%s.tres" % str(e.rival_id)), "%s rival resource exists" % e.id)
		f = d.get_next()
	d.list_dir_end()
	assert_gt(float(duels), 0.0, "the career has duels")
