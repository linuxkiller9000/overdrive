extends Control
# One power-up slot, Blur style: a glowing rounded chip with its icon and name. Selected = orange highlight.
const S = preload("res://ui/components/ui_style.gd")
const Icons = preload("res://ui/hud/powerup_icons.gd")
var id: String = ""
var selected: bool = false
var _f: DynamicFont = null
var _can_draw: bool = false
var _t0: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect_min_size = Vector2(150, 112)
	_can_draw = VisualServer.get_video_adapter_name() != ""
	if _can_draw:
		_f = S.glow_font(20, false)

func set_state(new_id: String, sel: bool) -> void:
	if new_id != id or sel != selected:
		if new_id != id:
			_t0 = OS.get_ticks_msec() * 0.001   # punch-in when the slot content changes
		id = new_id
		selected = sel
		update()

func _process(_d: float) -> void:
	update()

func _rr(r: Rect2, rad: float) -> PoolVector2Array:
	var p: PoolVector2Array = PoolVector2Array()
	var cs: Array = [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad), Vector2(r.position.x + rad, r.end.y - rad)]
	var st: Array = [PI, PI * 1.5, 0.0, PI * 0.5]
	for k in range(4):
		for i in range(6):
			var a: float = st[k] + float(i) / 5.0 * PI * 0.5
			p.append(cs[k] + Vector2(cos(a), sin(a)) * rad)
	return p

func _draw() -> void:
	if not _can_draw:
		return
	if id == "":
		# empty slot: a dim recess, so three empty slots read as empty rather than broken
		var eb: Rect2 = Rect2(Vector2(4, 8), Vector2(rect_size.x - 8, rect_size.y - 16))
		var es: PoolVector2Array = _rr(eb, 16.0)
		var el: PoolVector2Array = PoolVector2Array(es)
		el.append(es[0])
		draw_colored_polygon(es, Color(0.047, 0.047, 0.047, 0.20))
		draw_polyline(el, Color(0.45, 0.45, 0.45, 0.18), 2.0)
		return
	var now: float = OS.get_ticks_msec() * 0.001
	var has: bool = id != ""
	var accent: Color = S.ORANGE_HOT if selected else (Icons.color_of(id) if has else Color(0.42, 0.42, 0.42))
	var pop: float = 1.0 + max(0.0, 0.22 - (now - _t0)) * 1.6 if has else 1.0
	var lift: float = -6.0 if selected else 0.0
	var box: Rect2 = Rect2(Vector2(4, 8 + lift), Vector2(rect_size.x - 8, rect_size.y - 16))
	var shape: PoolVector2Array = _rr(box, 16.0)
	var line: PoolVector2Array = PoolVector2Array(shape)
	line.append(shape[0])
	var pulse: float = 0.6 + 0.4 * sin(now * 5.0) if selected else 0.5
	for g in range(3):
		draw_polyline(line, Color(accent.r, accent.g, accent.b, (0.12 + 0.1 * pulse) - g * 0.03), 5.0 + g * 4.0)
	draw_colored_polygon(shape, Color(0.047, 0.047, 0.047, 0.55) if not selected else Color(0.086, 0.086, 0.086, 0.62))
	draw_polyline(line, accent, 3.0 if selected else 2.0)
	if not has:
		draw_arc(box.position + box.size * Vector2(0.5, 0.42), 14.0, 0, TAU, 16, Color(0.46, 0.46, 0.46, 0.6), 2.0)
		return
	var c: Vector2 = box.position + Vector2(box.size.x * 0.5, box.size.y * 0.42)
	# icon medallion
	draw_circle(c, 33.0 * pop, Color(0, 0, 0, 0.35))
	draw_arc(c, 33.0 * pop, 0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.55), 2.0)
	Icons.draw(self, id, c, 25.0 * pop)
	var nm: String = Icons.NAMES.get(id, id.to_upper())
	var wdt: float = _f.get_string_size(nm).x
	draw_string(_f, Vector2(c.x - wdt * 0.5, box.end.y - 10.0), nm, S.TEXT if not selected else S.ORANGE_HOT)
