extends "res://addons/gut/test.gd"
# Career star rules, chapter gating and the fans/reputation ladder.
# Read-only: it builds its own event copies and never writes the save.

func _event_with(rules: Array) -> EventData:
	var e: EventData = load("res://data/events/ch1_01.tres") as EventData
	var c: EventData = e.duplicate() as EventData
	c.star_rules = PoolStringArray(rules)
	return c

func test_finish_rules_scale_with_position() -> void:
	var e: EventData = _event_with(["finish:1", "finish:2", "finish:3"])
	assert_eq(Progression.evaluate_stars(e, {"position": 1}), 3, "win takes all three")
	assert_eq(Progression.evaluate_stars(e, {"position": 2}), 2, "second takes two")
	assert_eq(Progression.evaluate_stars(e, {"position": 3}), 1, "third takes one")
	assert_eq(Progression.evaluate_stars(e, {"position": 4}), 0, "fourth takes none")

func test_contact_and_time_rules() -> void:
	var e: EventData = _event_with(["stunts:2", "takedowns:1", "time:100"])
	assert_eq(Progression.evaluate_stars(e, {"position": 5, "stunts": 2, "takedowns": 1, "race_time": 99.0}), 3, "all met")
	assert_eq(Progression.evaluate_stars(e, {"position": 5, "stunts": 2, "takedowns": 0, "race_time": 99.0}), 2, "no takedown")
	assert_eq(Progression.evaluate_stars(e, {"position": 5, "stunts": 0, "takedowns": 0, "race_time": 140.0}), 0, "nothing met")

func test_stars_never_exceed_three() -> void:
	var e: EventData = _event_with(["finish:1", "finish:2", "finish:3", "stunts:1"])
	assert_eq(Progression.evaluate_stars(e, {"position": 1, "stunts": 5}), 3, "capped at three")

func test_chapter_one_is_always_open_and_later_chapters_gate() -> void:
	var events: Array = []
	var d := Directory.new()
	d.open("res://data/events")
	d.list_dir_begin(true, true)
	var f: String = d.get_next()
	while f != "":
		if f.ends_with(".tres"):
			var e = load("res://data/events/" + f)
			if e != null and int(e.chapter) > 0:
				events.append(e)
		f = d.get_next()
	d.list_dir_end()
	assert_gt(float(events.size()), 0.0, "career events load")
	assert_true(Progression.chapter_unlocked(1, events, 0), "chapter 1 never gates")
	assert_false(Progression.chapter_unlocked(2, events, 9), "chapter 2 gates on stars")
	assert_false(Progression.chapter_unlocked(4, events, 27), "chapter 4 gates on stars")

func test_fans_rise_with_result_quality() -> void:
	var win: int = Progression.fans_for_result({"position": 1, "total_racers": 8, "stunts": 2, "takedowns": 1}, 3)
	var mid: int = Progression.fans_for_result({"position": 4, "total_racers": 8, "stunts": 0, "takedowns": 0}, 1)
	var last: int = Progression.fans_for_result({"position": 8, "total_racers": 8, "stunts": 0, "takedowns": 0}, 0)
	assert_gt(float(win), float(mid), "a win pulls more fans than fourth")
	assert_gt(float(mid), float(last), "fourth pulls more than last")
	assert_eq(last, 0, "last with nothing done pulls nobody")
	assert_true(win > 0, "fans are positive")

func test_reputation_tiers_are_ordered() -> void:
	assert_eq(Progression.REP_TIERS.size(), Progression.REP_NAMES.size(), "one name per tier")
	for i in range(1, Progression.REP_TIERS.size()):
		assert_gt(float(Progression.REP_TIERS[i]), float(Progression.REP_TIERS[i - 1]), "tier %d rises" % i)
	assert_true(Progression.reputation_multiplier() >= 1.0, "multiplier never below 1")
	assert_true(Progression.reputation_multiplier() <= 1.2, "multiplier capped")

func test_every_career_event_has_three_rules_and_a_real_track() -> void:
	var d := Directory.new()
	d.open("res://data/events")
	d.list_dir_begin(true, true)
	var f: String = d.get_next()
	while f != "":
		if f.ends_with(".tres"):
			var e = load("res://data/events/" + f)
			if e != null and int(e.chapter) > 0:
				assert_eq(e.star_rules.size(), 3, "%s has three star rules" % e.id)
				assert_true(ResourceLoader.exists(str(e.track_resource_path)), "%s track exists" % e.id)
		f = d.get_next()
	d.list_dir_end()
