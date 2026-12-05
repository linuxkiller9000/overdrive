extends Control
# Results, Blur style: the finishing position is the hero, stars and rewards sit
# beside it, the event's own star rules are listed with what was met.
# One draw pass for the graphics, labels on top, two action buttons at the bottom.

const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")

var _f_pos: DynamicFont
var _f_title: DynamicFont
var _f_big: DynamicFont
var _f_mid: DynamicFont
var _f_small: DynamicFont
var _f_tiny: DynamicFont
var _time: float = 0.0
var _credits_target: int = 0
var _xp_target: int = 0
var _credits_shown: float = 0.0
var _xp_shown: float = 0.0
var _credits_l: Label
var _xp_l: Label

func _ready() -> void:
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")
	_f_pos = S.font(190)
	_f_title = S.font(58)
	_f_big = S.font(64)
	_f_mid = S.font(34)
	_f_small = S.font(24, false)
	_f_tiny = S.font(18, false)
	_credits_l = Label.new()
	_xp_l = Label.new()
	set_process(true)
	_build()

func _build() -> void:
	var res: Dictionary = Game.last_race_results
	var rewards: Dictionary = res.get("rewards", {"credits": 1000, "xp": 500, "stars": 1})
	_credits_target = int(rewards.get("credits", 0))
	_xp_target = int(rewards.get("xp", 0))

	var t := Label.new()
	t.rect_position = Vector2(760, 96)
	t.rect_size = Vector2(1080, 80)
	S.float_label(t, 58, S.TEXT)
	t.text = str(rewards.get("event_title", "RACE")).to_upper() if bool(rewards.get("career", false)) else "QUICK RACE"
	add_child(t)

	var sub := Label.new()
	sub.rect_position = Vector2(762, 176)
	sub.rect_size = Vector2(1080, 40)
	S.float_label(sub, 26, S.MUTED)
	var ev = _event(res)
	sub.text = ("%s  ·  %d LAPS" % [str(ev.mode).to_upper(), int(ev.laps)]) if ev != null else "FREE RUN"
	add_child(sub)

	_credits_l.rect_position = Vector2(762, 288)
	_credits_l.rect_size = Vector2(400, 60)
	S.float_label(_credits_l, 44, S.ORANGE)
	_credits_l.text = "+CR 0"
	add_child(_credits_l)

	_xp_l.rect_position = Vector2(762, 356)
	_xp_l.rect_size = Vector2(400, 60)
	S.float_label(_xp_l, 44, S.CYAN)
	_xp_l.text = "+XP 0"
	add_child(_xp_l)

	var fans := Label.new()
	fans.rect_position = Vector2(762, 424)
	fans.rect_size = Vector2(900, 44)
	S.float_label(fans, 30, S.GREEN)
	fans.text = "+FANS %s   ·   %s" % [_commas(int(rewards.get("fans", 0))), str(rewards.get("reputation", Progression.reputation_name()))]
	add_child(fans)

	# rules met / missed
	var y: float = 520.0
	if ev != null and int(ev.chapter) > 0:
		var rs: Dictionary = {
			"position": int(res.get("position", 99)),
			"stunts": int(res.get("stunts", 0)),
			"takedowns": int(res.get("takedowns", 0)),
			"race_time": float(res.get("race_time", 9999.0))
		}
		var earned: int = Progression.evaluate_stars(ev, rs)
		var head := Label.new()
		head.rect_position = Vector2(762, y - 30)
		head.rect_size = Vector2(700, 36)
		S.float_label(head, 20, S.MUTED)
		head.text = "EVENT OBJECTIVES"
		add_child(head)
		for i in range(ev.star_rules.size()):
			var l := Label.new()
			l.rect_position = Vector2(762, y + float(i) * 44.0)
			l.rect_size = Vector2(760, 40)
			S.float_label(l, 28, S.ORANGE if i < earned else Color(0.45, 0.49, 0.58))
			l.text = "%s   %s" % ["MET " if i < earned else "MISS", _rule_text(str(ev.star_rules[i]))]
			add_child(l)
		y += float(ev.star_rules.size()) * 44.0 + 34.0

	var total := Label.new()
	total.rect_position = Vector2(762, y)
	total.rect_size = Vector2(760, 40)
	S.float_label(total, 26, S.CYAN)
	total.text = ("CAREER STARS  %d" % int(rewards.get("total_stars", 0))) if bool(rewards.get("career", false)) else "QUICK RACE  ·  STARS ARE SCORED ON THE CAREER BOARD"
	add_child(total)
	if bool(rewards.get("career", false)):
		var pts_l := Label.new()
		pts_l.rect_position = Vector2(762, y + 46)
		pts_l.rect_size = Vector2(760, 40)
		S.float_label(pts_l, 26, Color("#D4AF37"))
		pts_l.text = "CHAMPIONSHIP  +%d PTS   ·   %d TOTAL" % [int(rewards.get("points", 0)), int(rewards.get("total_points", 0))]
		add_child(pts_l)

	# buttons, bottom right: Blur flow is RETRY / CONTINUE, hub stays one tap away
	var retry := Act.new()
	add_child(retry)
	retry.setup("RETRY RACE", "ghost")
	retry.rect_position = Vector2(810, 880)
	retry.connect("pressed", self, "_on_retry")

	var cont := Act.new()
	add_child(cont)
	cont.setup("CONTINUE", "primary")
	cont.rect_position = Vector2(1170, 880)
	cont.connect("pressed", self, "_on_continue")

	var hub := Act.new()
	add_child(hub)
	hub.setup("MAIN HUB", "ghost")
	hub.rect_position = Vector2(1500, 880)
	hub.connect("pressed", self, "_on_hub")
	cont.grab_focus()

func _process(d: float) -> void:
	_time += d
	_credits_shown = min(float(_credits_target), _credits_shown + max(400.0, float(_credits_target) * 1.6) * d)
	_xp_shown = min(float(_xp_target), _xp_shown + max(120.0, float(_xp_target) * 1.6) * d)
	_credits_l.text = "+CR %s" % _commas(int(_credits_shown))
	_xp_l.text = "+XP %s" % _commas(int(_xp_shown))
	update()

func _draw() -> void:
	var w: float = rect_size.x
	var h: float = rect_size.y
	draw_rect(Rect2(0, 0, w, h), Color("#14161A"))
	var bands: int = 60
	for i in range(bands):
		var t01: float = float(i) / float(bands)
		draw_rect(Rect2(0, float(i) * 9.0, w, 9.0), Color(0.95, 0.64, 0.23, 0.012 * pow(1.0 - t01, 1.8)))
	# hero position
	var res: Dictionary = Game.last_race_results
	var pos: int = int(res.get("position", 1))
	var total: int = int(res.get("total_racers", 8))
	draw_string(_f_pos, Vector2(96, 330), "P%d" % pos, S.ORANGE if pos <= 3 else S.TEXT)
	draw_string(_f_mid, Vector2(112, 392), "OF %d" % total, S.MUTED)
	draw_string(_f_mid, Vector2(112, 452), _clock(float(res.get("race_time", 0.0))), S.TEXT)
	# stars
	var stars: int = int(res.get("rewards", {}).get("stars", 0))
	for i in range(3):
		var c: Vector2 = Vector2(104.0 + float(i) * 86.0, 540.0)
		var p: PoolVector2Array = PoolVector2Array([c + Vector2(0, -34), c + Vector2(34, 0), c + Vector2(0, 34), c + Vector2(-34, 0)])
		if i < stars:
			draw_colored_polygon(p, S.ORANGE)
		else:
			draw_polyline(PoolVector2Array([p[0], p[1], p[2], p[3], p[0]]), Color(0.45, 0.45, 0.45), 3.0)
	draw_string(_f_tiny, Vector2(104, 606), "STARS THIS RACE", S.MUTED)
	# full standings: every racer, not only the local player's row
	var standings: Array = res.get("standings", [])
	if standings.size() > 0:
		draw_string(_f_tiny, Vector2(96, 646), "STANDINGS", S.MUTED)
		var y2: float = 664.0
		for i in range(standings.size()):
			if y2 > 872.0:
				break
			var row: Dictionary = standings[i]
			var me: bool = bool(row.get("is_player", false))
			var place: int = int(row.get("pos", i + 1))
			draw_string(_f_small, Vector2(96, y2), "P%d" % place, S.ORANGE if place == 1 else S.MUTED)
			draw_string(_f_small, Vector2(156, y2), str(row.get("name", "")), S.ORANGE if me else S.TEXT)
			var gap: String = str(row.get("time_text", ""))
			if gap == "":
				gap = "LEADER" if place == 1 else "+%d m" % int(round(float(row.get("gap_m", 0.0))))
			var gw: float = _f_tiny.get_string_size(gap).x
			draw_string(_f_tiny, Vector2(468 - gw, y2), gap, S.MUTED)
			draw_string(_f_tiny, Vector2(486, y2), "%d PTS" % int(row.get("points", 0)), S.CYAN)
			y2 += 26.0
	# divider
	draw_rect(Rect2(700, 96, 2, 700), Color("#14161A"))
	# the rule sits under the right column only, so it does not cut through the standings
	draw_rect(Rect2(700, 812, w - 796, 2), Color("#14161A"))

func _event(res: Dictionary):
	var id: String = str(res.get("event_id", ""))
	if id == "":
		return null
	var d: Directory = Directory.new()
	if d.open("res://data/events") != OK:
		return null
	d.list_dir_begin(true, true)
	var fn: String = d.get_next()
	while fn != "":
		if fn.ends_with(".tres"):
			var e = load("res://data/events/" + fn)
			if e != null and str(e.id) == id:
				d.list_dir_end()
				return e
		fn = d.get_next()
	d.list_dir_end()
	return null

func _rule_text(rule: String) -> String:
	var parts: PoolStringArray = rule.split(":")
	if parts.size() != 2:
		return rule.to_upper()
	var n: float = float(parts[1])
	match parts[0]:
		"finish":
			return "WIN THE RACE" if int(n) == 1 else "FINISH P%d OR BETTER" % int(n)
		"stunts":
			return "%d STUNTS" % int(n)
		"takedowns":
			return "%d TAKEDOWNS" % int(n)
		"time":
			return "FINISH UNDER %s" % _clock(n)
	return rule.to_upper()

func _clock(t: float) -> String:
	var m: int = int(t) / 60
	var s: float = t - float(m * 60)
	return "%d:%04.1f" % [m, s]

func _commas(v: int) -> String:
	var s: String = str(abs(v))
	var out: String = ""
	var c: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return out

func _on_continue() -> void:
	var career: bool = bool(Game.last_race_results.get("rewards", {}).get("career", false))
	if career:
		SceneLoader.change_scene("res://ui/screens/CareerMap.tscn")
	else:
		SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _on_retry() -> void:
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_hub() -> void:
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
