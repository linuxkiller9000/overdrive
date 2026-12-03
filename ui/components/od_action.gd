extends Button
# Skewed arcade action button. kind: "primary" (orange fill), "outline" (cyan), "ghost".
const S = preload("res://ui/components/ui_style.gd")

var kind: String = "primary"
var label: String = ""
var _f: DynamicFont

func setup(l: String, k: String) -> void:
	label = l
	kind = k
	flat = true
	focus_mode = Control.FOCUS_ALL
	rect_min_size = Vector2(300, 80)
	_f = S.font(34)
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_stylebox_override(st, StyleBoxEmpty.new())
	connect("mouse_entered", self, "update")
	connect("mouse_exited", self, "update")
	connect("focus_entered", self, "update")
	connect("focus_exited", self, "update")

func _draw() -> void:
	var hot: bool = has_focus() or is_hovered()
	var r: Rect2 = Rect2(Vector2.ZERO, rect_size)
	var poly: PoolVector2Array = S.skew_rect(r, 26.0)
	var tc: Color = S.TEXT
	if kind == "primary":
		if hot:
			draw_colored_polygon(S.skew_rect(Rect2(-6, -6, r.size.x + 12, r.size.y + 12), 28.0), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.25))
		draw_colored_polygon(poly, S.ORANGE_HOT if hot else S.ORANGE)
		tc = Color(0.073, 0.073, 0.073)
	elif kind == "outline":
		draw_colored_polygon(poly, Color(0.059, 0.176, 0.392, 0.7) if hot else Color(0.067, 0.067, 0.067, 0.7))
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), S.CYAN, 3.0 if hot else 2.0)
		tc = S.CYAN
	else:
		draw_colored_polygon(poly, Color(0.201, 0.201, 0.201, 0.85) if hot else Color(0.08, 0.08, 0.08, 0.8))
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.45, 0.5, 0.6, 0.9) if hot else Color(0.28, 0.28, 0.28, 0.9), 2.0)
	var w: float = _f.get_string_size(label).x
	draw_string(_f, Vector2((r.size.x - w) * 0.5, r.size.y * 0.5 + 11.0), label, tc)
