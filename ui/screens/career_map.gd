extends Control
# Career board: a Blur-style event board. Chapters down the left rail, the
# chapter's events as a list of cards, stars earned per event, and a gate on
# total stars. Everything is drawn in one pass so the type and the accents
# line up exactly; clicks are hit-tested against the same geometry.

const S = preload("res://ui/components/ui_style.gd")
const Roster = preload("res://core/car_roster.gd")

const RAIL_W: float = 380.0
const CX: float = 440.0
const CW: float = 1400.0
const ROWS_TOP: float = 244.0
const ROW_H: float = 100.0
const ROW_GAP: float = 12.0

const CHAPTER_NAMES: Array = ["CIRCUIT ROOKIE", "EUROPEAN SEASON", "WILD COUNTRY", "OVERDRIVE"]
const CHAPTER_SUB: Array = ["Learn the racing line", "The classic circuits", "Canyon, coast and snow", "The real thing"]

var _chapters: Array = []          # [{n, name, sub, stars_req, events: Array}]
var _ch: int = 0
var _ev: int = 0
var _f_big: DynamicFont
var _f_num: DynamicFont
var _f_name: DynamicFont
var _f_small: DynamicFont
var _f_tiny: DynamicFont
var _f_btn: DynamicFont
var _f_btn_sm: DynamicFont
var _start_rect: Rect2
var _tune_rect: Rect2
var _back_rect: Rect2
var _time: float = 0.0

var _warn: String = ""
var _warn_t: float = 0.0

func _ready() -> void:
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")
	_f_big = S.font(56)
	_f_num = S.font(34)
	_f_name = S.font(30)
	_f_small = S.font(20, false)
	_f_tiny = S.font(17, false)
	_f_btn = S.font(36)
	_f_btn_sm = S.font(24)
	_load_events()
	_restore_selection()
	set_process(true)

func _process(d: float) -> void:
	if _warn_t > 0.0:
		_warn_t = max(0.0, _warn_t - d)
		update()
	_time += d
	if int(_time * 4.0) % 2 == 0:
		update()

func _load_events() -> void:
	var by_ch: Dictionary = {}
	var dir: Directory = Directory.new()
	if dir.open("res://data/events") == OK:
		dir.list_dir_begin(true, true)
		var fn: String = dir.get_next()
		while fn != "":
			if fn.ends_with(".tres"):
				var ev = load("res://data/events/" + fn)
				if ev != null and int(ev.chapter) > 0:
					var c: int = int(ev.chapter)
					if not by_ch.has(c):
						by_ch[c] = []
					by_ch[c].append(ev)
			fn = dir.get_next()
		dir.list_dir_end()
	var keys: Array = by_ch.keys()
	keys.sort()
	_chapters = []
	for c in keys:
		var evs: Array = by_ch[c]
		evs.sort_custom(self, "_sort_events")
		var nm: String = CHAPTER_NAMES[c - 1] if c - 1 < CHAPTER_NAMES.size() else "CHAPTER %d" % c
		var sub: String = CHAPTER_SUB[c - 1] if c - 1 < CHAPTER_SUB.size() else ""
		_chapters.append({"n": c, "name": nm, "sub": sub, "stars_req": 9 * (c - 1), "events": evs})

func _sort_events(a, b) -> bool:
	return a.id < b.id

func _restore_selection() -> void:
	var last: String = str(Save.data.get("career_last_event", ""))
	if last != "":
		for ci in range(_chapters.size()):
			var evs: Array = _chapters[ci]["events"]
			for ei in range(evs.size()):
				if evs[ei].id == last:
					_ch = ci
					_ev = ei
					return

func _chapter_open(ci: int) -> bool:
	if ci < 0 or ci >= _chapters.size():
		return false
	var ch: Dictionary = _chapters[ci]
	return Progression.chapter_unlocked(int(ch["n"]), _all_events(), int(ch["stars_req"]))

func _all_events() -> Array:
	var out: Array = []
	for ch in _chapters:
		for e in ch["events"]:
			out.append(e)
	return out

func _chapter_stars(ci: int) -> int:
	if ci < 0 or ci >= _chapters.size():
		return 0
	var total: int = 0
	for e in _chapters[ci]["events"]:
		total += Progression.get_event_stars(e.id)
	return total

func _chapter_points(ci: int) -> int:
	if ci < 0 or ci >= _chapters.size():
		return 0
	var total: int = 0
	for e in _chapters[ci]["events"]:
		total += Progression.get_event_points(e.id)
	return total

func _chapter_possible(ci: int) -> int:
	if ci < 0 or ci >= _chapters.size():
		return 0
	return _chapters[ci]["events"].size() * 3

func _cur_event():
	if _ch < 0 or _ch >= _chapters.size():
		return null
	var evs: Array = _chapters[_ch]["events"]
	if evs.size() == 0:
		return null
	return evs[clamp(_ev, 0, evs.size() - 1)]

# ---- drawing ---------------------------------------------------------------

func _txt(f: DynamicFont, x: float, y: float, t: String, col: Color) -> void:
	draw_string(f, Vector2(x, y), t, col)

func _txt_r(f: DynamicFont, xr: float, y: float, t: String, col: Color) -> void:
	draw_string(f, Vector2(xr - f.get_string_size(t).x, y), t, col)

func _diamond(c: Vector2, r: float, col: Color, filled: bool) -> void:
	var p: PoolVector2Array = PoolVector2Array([
		c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if filled:
		draw_colored_polygon(p, col)
	else:
		draw_polyline(PoolVector2Array([p[0], p[1], p[2], p[3], p[0]]), col, 2.0)

func _row_y(i: int) -> float:
	return ROWS_TOP + float(i) * (ROW_H + ROW_GAP)

func _draw() -> void:
	var w: float = rect_size.x
	var h: float = rect_size.y
	# background
	draw_rect(Rect2(0, 0, w, h), Color("#14161A"))
	# soft warm wash behind the header, fading down into the board
	var bands: int = 48
	for i in range(bands):
		var t01: float = float(i) / float(bands)
		var a: float = 0.011 * pow(1.0 - t01, 1.6)
		draw_rect(Rect2(RAIL_W, float(i) * 6.0, w - RAIL_W, 6.0), Color(0.95, 0.64, 0.23, a))
	# rail
	draw_rect(Rect2(0, 0, RAIL_W, h), Color("#14161A"))
	draw_rect(Rect2(RAIL_W - 2, 0, 2, h), Color("#14161A"))
	_txt(_f_tiny, 48, 76, "OVERDRIVE", S.ORANGE)
	_txt(_f_name, 48, 120, "CAREER", S.TEXT)
	draw_rect(Rect2(48, 138, 60, 3), S.ORANGE)
	for ci in range(_chapters.size()):
		_draw_chapter_tab(ci)
	# header
	var ch: Dictionary = _chapters[_ch] if _ch < _chapters.size() else {"n": 1, "name": "", "sub": "", "stars_req": 0}
	_txt(_f_tiny, CX, 62, "CAREER  //  CHAPTER %02d" % int(ch["n"]), S.CYAN)
	_txt(_f_big, CX, 126, str(ch["name"]), S.TEXT)
	var evs: Array = ch.get("events", [])
	_txt(_f_small, CX, 166, "%d OF %d EVENTS  ·  %d / %d STARS  ·  %d PTS  ·  %s" % [
		_cleared(evs), evs.size(), _chapter_stars(_ch), _chapter_possible(_ch), _chapter_points(_ch), str(ch["sub"]).to_upper()], S.MUTED)
	var total: int = Progression.get_total_career_stars()
	_txt_r(_f_big, CX + CW, 112, str(total), S.ORANGE)
	_txt_r(_f_tiny, CX + CW, 140, "CAREER STARS", S.MUTED)
	_txt_r(_f_small, CX + CW, 172, "%s CR   ·   %s FANS   ·   %s" % [
		_commas(int(Save.data.get("credits", 0))), _commas(Progression.get_fans()), Progression.reputation_name()], S.MUTED)
	draw_rect(Rect2(CX, 196, CW, 2), Color("#14161A"))
	# rows
	var open_ch: bool = _chapter_open(_ch)
	for i in range(evs.size()):
		_draw_row(i, evs[i], open_ch)
	# footer
	_draw_footer(evs)
	# rail footer
	_txt(_f_tiny, 48, 946, "ARROWS  SELECT", S.MUTED)
	_txt(_f_tiny, 48, 972, "ENTER   RACE", S.MUTED)
	_txt(_f_tiny, 48, 998, "ESC     BACK", S.MUTED)
	_draw_tune()
	_draw_back()

func _draw_tune() -> void:
	_tune_rect = Rect2(48, 866, 288, 56)
	var poly: PoolVector2Array = S.skew_rect(_tune_rect, 18.0)
	draw_colored_polygon(poly, Color(0.092, 0.092, 0.092, 0.9))
	draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), S.ORANGE, 2.0)
	var f: DynamicFont = _f_btn_sm
	var lbl: String = "TUNE CAR"
	draw_string(f, Vector2(_tune_rect.position.x + (_tune_rect.size.x - f.get_string_size(lbl).x) * 0.5, _tune_rect.position.y + 36), lbl, S.ORANGE)

func _cleared(evs: Array) -> int:
	var n: int = 0
	for e in evs:
		if Progression.get_event_stars(e.id) > 0:
			n += 1
	return n

func _draw_chapter_tab(ci: int) -> void:
	var ch: Dictionary = _chapters[ci]
	var y: float = 200.0 + float(ci) * 132.0
	var open: bool = _chapter_open(ci)
	var sel: bool = ci == _ch
	if sel:
		draw_rect(Rect2(0, y, RAIL_W, 120), Color("#14161A"))
		draw_rect(Rect2(0, y, 6, 120), S.ORANGE)
	var num_col: Color = S.ORANGE if sel else (S.MUTED if open else Color(0.357, 0.357, 0.357))
	_txt(_f_num, 48, y + 44, "%02d" % int(ch["n"]), num_col)
	var name_col: Color = S.TEXT if open else Color(0.42, 0.46, 0.54)
	if not open:
		name_col = Color(0.417, 0.417, 0.417)
	_txt(_f_small, 48, y + 76, str(ch["name"]), name_col)
	var stars: int = _chapter_stars(ci)
	if open:
		_txt(_f_tiny, 48, y + 102, "%d / %d STARS  ·  %d PTS" % [stars, _chapter_possible(ci), _chapter_points(ci)], S.MUTED)
		var filled: float = float(stars) / max(1.0, float(_chapter_possible(ci)))
		draw_rect(Rect2(48, y + 110, 240, 3), Color("#14161A"))
		draw_rect(Rect2(48, y + 110, 240 * filled, 3), S.ORANGE)
	else:
		_txt(_f_tiny, 48, y + 102, "NEEDS %d STARS" % int(ch["stars_req"]), Color(0.55, 0.42, 0.3))

func _draw_row(i: int, ev, open_ch: bool) -> void:
	var y: float = _row_y(i)
	var sel: bool = i == _ev
	var locked: bool = not open_ch
	var r: Rect2 = Rect2(CX, y, CW, ROW_H)
	if sel:
		draw_colored_polygon(S.skew_rect(r, 18.0), Color(0.95, 0.64, 0.23, 0.13))
		draw_polyline(PoolVector2Array([S.skew_rect(r, 18.0)[0], S.skew_rect(r, 18.0)[1], S.skew_rect(r, 18.0)[2], S.skew_rect(r, 18.0)[3], S.skew_rect(r, 18.0)[0]]), Color(0.95, 0.64, 0.23, 0.55), 2.0)
	else:
		draw_rect(r, Color(0.061, 0.061, 0.061, 0.72))
	draw_rect(Rect2(CX, y, 5 if sel else 3, ROW_H), S.ORANGE if sel else Color("#14161A"))
	var dim: float = 1.0
	if locked:
		dim = 0.42
	var title_col: Color = S.ORANGE if sel else S.TEXT
	title_col.a = dim
	var muted: Color = S.MUTED
	muted.a = dim
	_txt(_f_num, CX + 30, y + 62, "%02d" % (i + 1), muted)
	_txt(_f_num, CX + 96, y + 48, str(ev.title), title_col)
	var track_name: String = _track_label(str(ev.track_resource_path))
	_txt(_f_small, CX + 96, y + 78, "%s  ·  %s  ·  %d LAPS  ·  %d AI" % [track_name, str(ev.mode).to_upper(), int(ev.laps), int(ev.ai_count)], muted)
	# stars
	var got: int = Progression.get_event_stars(ev.id)
	for s in range(3):
		var c: Vector2 = Vector2(CX + CW - 330 + float(s) * 40.0, y + ROW_H * 0.5)
		if locked:
			_diamond(c, 12, Color(0.38, 0.38, 0.38), false)
		elif s < got:
			_diamond(c, 12, S.ORANGE, true)
		else:
			_diamond(c, 12, Color(0.42, 0.46, 0.55), false)
	if locked:
		_txt_r(_f_small, CX + CW - 30, y + 60, "LOCKED", Color(0.6, 0.44, 0.32))
	else:
		var lab: String = "CLEARED" if got >= 3 else ("%d / 3 STARS" % got)
		var ep: int = Progression.get_event_points(ev.id)
		if ep > 0:
			lab += "  ·  %d PTS" % ep
		_txt_r(_f_small, CX + CW - 30, y + 60, lab, S.ORANGE if got >= 3 else S.MUTED)

func _draw_footer(evs: Array) -> void:
	draw_rect(Rect2(CX, 944, CW, 2), Color("#14161A"))
	var ev = _cur_event()
	if ev == null:
		return
	var open_ch: bool = _chapter_open(_ch)
	var desc_col: Color = S.TEXT if open_ch else Color(0.487, 0.487, 0.487)
	var desc_txt: String = str(ev.desc)
	if str(ev.rival_id) != "":
		var rv = _rival(ev)
		if rv != null:
			desc_txt = str(rv.tagline)
			if str(ev.desc) != str(rv.tagline) and str(ev.desc) != "":
				desc_txt += "  ·  " + str(ev.desc)
	_txt(_f_small, CX, 992, desc_txt, desc_col)
	var mine: int = _car_rank()
	var rec: int = int(ev.recommended_rank)
	var rank_col: Color = S.MUTED
	if rec > 0 and mine + 300 < rec:
		rank_col = S.RED
	elif rec > 0 and mine + 120 < rec:
		rank_col = S.ORANGE
	_txt(_f_tiny, CX, 1026, "REWARD  %s CR  ·  %s XP  ·  RECOMMENDED RANK %s  ·  YOUR CAR %s" % [
		_commas(int(ev.reward_credits)), _commas(int(ev.reward_xp)), _commas(rec), _commas(mine)], rank_col)
	if _warn_t > 0.0 and _warn != "":
		_txt(_f_small, CX, 1058, _warn, S.RED)
	# start button
	var pulse: float = 0.0
	if open_ch:
		pulse = 0.12 + 0.08 * sin(_time * 4.0)
	_start_rect = Rect2(CX + CW - 340, 962, 340, 78)
	var poly: PoolVector2Array = S.skew_rect(_start_rect, 24.0)
	if open_ch:
		draw_colored_polygon(S.skew_rect(Rect2(_start_rect.position.x - 6, _start_rect.position.y - 6, _start_rect.size.x + 12, _start_rect.size.y + 12), 26.0), Color(0.95, 0.64, 0.23, pulse))
		draw_colored_polygon(poly, S.ORANGE_HOT)
	else:
		draw_colored_polygon(poly, Color(0.112, 0.112, 0.112, 0.9))
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.329, 0.329, 0.329), 2.0)
	var lbl: String = "RACE" if open_ch else "LOCKED"
	var fc: Color = Color(0.073, 0.073, 0.073) if open_ch else Color(0.429, 0.429, 0.429)
	var f: DynamicFont = _f_btn
	draw_string(f, Vector2(_start_rect.position.x + (_start_rect.size.x - f.get_string_size(lbl).x) * 0.5, _start_rect.position.y + 52), lbl, fc)

func _draw_back() -> void:
	_back_rect = Rect2(48, 1016, 240, 52)
	var poly: PoolVector2Array = S.skew_rect(_back_rect, 16.0)
	draw_colored_polygon(poly, Color(0.092, 0.092, 0.092, 0.9))
	draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.337, 0.337, 0.337), 2.0)
	var f: DynamicFont = _f_btn_sm
	var lbl: String = "BACK"
	draw_string(f, Vector2(_back_rect.position.x + (_back_rect.size.x - f.get_string_size(lbl).x) * 0.5, _back_rect.position.y + 35), lbl, S.MUTED)

func _rival(ev):
	var p: String = "res://data/rivals/%s.tres" % str(ev.rival_id)
	if not ResourceLoader.exists(p):
		return null
	return load(p)

func _track_label(path: String) -> String:
	var base: String = path.get_file().get_basename()
	return base.replace("_", " ").to_upper()

func _commas(v: int) -> String:
	var s: String = str(abs(v))
	var out: String = ""
	var c: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if v < 0 else "") + out

# ---- input -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.scancode:
			KEY_UP, KEY_W:
				_move_event(-1)
			KEY_DOWN, KEY_S:
				_move_event(1)
			KEY_LEFT, KEY_A:
				_move_chapter(-1)
			KEY_RIGHT, KEY_D:
				_move_chapter(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_start()
			KEY_ESCAPE, KEY_BACKSPACE:
				_back()
	elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		_click(event.position)

func _move_event(d: int) -> void:
	var evs: Array = _chapters[_ch]["events"]
	_ev = int(clamp(_ev + d, 0, evs.size() - 1))
	update()

func _move_chapter(d: int) -> void:
	_ch = int(clamp(_ch + d, 0, _chapters.size() - 1))
	_ev = 0
	update()

func _click(p: Vector2) -> void:
	for ci in range(_chapters.size()):
		var y: float = 200.0 + float(ci) * 132.0
		if p.x < RAIL_W and p.y >= y and p.y <= y + 120:
			_ch = ci
			_ev = 0
			update()
			return
	var evs: Array = _chapters[_ch]["events"]
	for i in range(evs.size()):
		var ry: float = _row_y(i)
		if p.x >= CX and p.x <= CX + CW and p.y >= ry and p.y <= ry + ROW_H:
			if i == _ev:
				_start()
			else:
				_ev = i
				update()
			return
	if _start_rect.has_point(p):
		_start()
		return
	if _tune_rect.has_point(p):
		_open_tune()
		return
	if _back_rect.has_point(p):
		_back()

func _car_rank() -> int:
	var car = load(Game.selected_car_path)
	if car == null:
		return 0
	return Progression.get_effective_rank(car)

func _start() -> void:
	if not _chapter_open(_ch):
		return
	var ev = _cur_event()
	if ev == null:
		return
	# Rank gate: a car far under the recommended rank is turned away with a pointer to the
	# garage instead of being sent out to lose. The economy pays an underdog bonus for the
	# events it does allow.
	var rec: int = int(ev.recommended_rank)
	if rec > 0 and _car_rank() + 300 < rec:
		_warn = "CAR RANK %s IS BELOW %s - TUNE IT IN THE GARAGE" % [_commas(_car_rank()), _commas(rec)]
		_warn_t = 3.5
		Audio.play_ui_back()
		return
	Game.selected_event_path = ev.resource_path
	if str(ev.track_resource_path) != "" and ResourceLoader.exists(str(ev.track_resource_path)):
		Game.selected_track_path = str(ev.track_resource_path)
	# Career events set their own laps and grid; drop any quick-race overrides.
	Game.quick_laps = -1
	Game.quick_ai = -1
	Save.data["career_last_event"] = ev.id
	Save.save_game()
	get_tree().change_scene("res://race/Race.tscn")

func _open_tune() -> void:
	# Career credits are the main income, so the parts shop has to be reachable from here
	# and come back here.
	Audio.play_ui_click()
	Game.tune_return = "res://ui/screens/CareerMap.tscn"
	get_tree().change_scene("res://ui/screens/Upgrades.tscn")

func _back() -> void:
	get_tree().change_scene("res://ui/screens/MainMenu.tscn")
