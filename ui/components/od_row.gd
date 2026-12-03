extends Button
# Arcade setting row: one clickable card with an icon, title, description and (for toggles) a glowing switch.
const S = preload("res://ui/components/ui_style.gd")

var icon_kind: String = "gfx"
var title: String = ""
var desc: String = ""
var is_toggle: bool = true
var _f_title: DynamicFont
var _f_desc: DynamicFont
var _f_state: DynamicFont

func setup(kind: String, t: String, d: String, toggle: bool) -> void:
	icon_kind = kind
	title = t
	desc = d
	is_toggle = toggle
	toggle_mode = toggle
	flat = true
	focus_mode = Control.FOCUS_ALL
	rect_min_size = Vector2(0, 110)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_f_title = S.font(30)
	_f_desc = S.font(19, false)
	_f_state = S.font(22)
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_stylebox_override(st, StyleBoxEmpty.new())
	connect("mouse_entered", self, "update")
	connect("mouse_exited", self, "update")
	connect("focus_entered", self, "update")
	connect("focus_exited", self, "update")
	connect("toggled", self, "_on_toggled")

func _on_toggled(_on: bool) -> void:
	update()

func _draw() -> void:
	var hot: bool = has_focus() or is_hovered()
	var r: Rect2 = Rect2(Vector2.ZERO, rect_size)
	var skew: float = 18.0
	var poly: PoolVector2Array = S.skew_rect(r, skew)
	draw_colored_polygon(poly, S.CARD_HOT if hot else S.CARD)
	# left accent edge
	var acc: Color = S.ORANGE if hot else Color(0.28, 0.28, 0.28, 0.9)
	draw_colored_polygon(PoolVector2Array([Vector2(0, r.end.y), Vector2(skew, 0), Vector2(skew + 7.0, 0), Vector2(7.0, r.end.y)]), acc)
	if hot:
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.55), 2.0)
	# icon medallion
	var c: Vector2 = Vector2(skew + 58.0, r.size.y * 0.5)
	draw_circle(c, 31.0, Color(0, 0, 0, 0.35))
	draw_arc(c, 31.0, 0, TAU, 32, Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.8 if hot else 0.4), 2.0)
	S.icon(self, icon_kind, c, 14.0, S.ORANGE_HOT if hot else S.TEXT)
	# text
	var tx: float = skew + 110.0
	draw_string(_f_title, Vector2(tx, r.size.y * 0.5 - 3.0), title, S.TEXT)
	draw_string(_f_desc, Vector2(tx, r.size.y * 0.5 + 24.0), desc, S.MUTED)
	if is_toggle:
		var on: bool = pressed
		var px: float = r.size.x - 150.0
		var pill: Rect2 = Rect2(px, r.size.y * 0.5 - 17.0, 84.0, 34.0)
		var col: Color = S.GREEN if on else Color(0.329, 0.329, 0.329)
		if on:
			draw_rect(Rect2(pill.position - Vector2(6, 6), pill.size + Vector2(12, 12)), Color(col.r, col.g, col.b, 0.12))
			draw_rect(Rect2(pill.position - Vector2(3, 3), pill.size + Vector2(6, 6)), Color(col.r, col.g, col.b, 0.22))
		draw_rect(pill, Color(0.039, 0.039, 0.039, 0.95))
		draw_rect(pill, col, false, 2.0)
		var kx: float = pill.position.x + (pill.size.x - 30.0) if on else pill.position.x + 4.0
		draw_rect(Rect2(kx, pill.position.y + 4.0, 26.0, 26.0), col)
		draw_string(_f_state, Vector2(pill.end.x + 14.0, r.size.y * 0.5 + 8.0), "ON" if on else "OFF", col)
	else:
		var ax: float = r.size.x - 70.0
		var ay: float = r.size.y * 0.5
		var cc: Color = S.CYAN if hot else S.MUTED
		draw_polyline(PoolVector2Array([Vector2(ax, ay - 14), Vector2(ax + 14, ay), Vector2(ax, ay + 14)]), cc, 4.0)
		draw_polyline(PoolVector2Array([Vector2(ax - 18, ay - 14), Vector2(ax - 4, ay), Vector2(ax - 18, ay + 14)]), Color(cc.r, cc.g, cc.b, 0.5), 4.0)
