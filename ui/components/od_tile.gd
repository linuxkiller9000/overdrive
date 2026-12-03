extends Button
# Big selectable tile (graphics preset). Radio behaviour comes from a shared ButtonGroup.
const S = preload("res://ui/components/ui_style.gd")

var big: String = ""
var small: String = ""
var _fb: DynamicFont
var _fs: DynamicFont

func setup(b: String, s: String, g: ButtonGroup) -> void:
	big = b
	small = s
	toggle_mode = true
	group = g
	flat = true
	focus_mode = Control.FOCUS_ALL
	rect_min_size = Vector2(0, 150)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb = S.font(44)
	_fs = S.font(20, false)
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_stylebox_override(st, StyleBoxEmpty.new())
	connect("mouse_entered", self, "update")
	connect("mouse_exited", self, "update")
	connect("focus_entered", self, "update")
	connect("focus_exited", self, "update")
	connect("toggled", self, "_on_t")

func _on_t(_o: bool) -> void:
	update()
	var p: Node = get_parent()
	if p != null:
		for c in p.get_children():
			if c is Control:
				c.update()

func _draw() -> void:
	var sel: bool = pressed
	var hot: bool = has_focus() or is_hovered()
	var r: Rect2 = Rect2(Vector2.ZERO, rect_size)
	var poly: PoolVector2Array = S.skew_rect(r, 22.0)
	if sel:
		draw_colored_polygon(poly, S.ORANGE)
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(1, 0.85, 0.55, 0.9), 3.0)
		draw_rect(Rect2(poly[0].x, 0, r.size.x - 22.0, r.size.y * 0.42), Color(1, 1, 1, 0.10))
	else:
		draw_colored_polygon(poly, S.CARD_HOT if hot else S.CARD)
		draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.6) if hot else Color(0.28, 0.28, 0.28, 0.9), 2.0)
	var tc: Color = Color(0.073, 0.073, 0.073) if sel else S.TEXT
	var sc: Color = Color(0.25, 0.17, 0.05) if sel else S.MUTED
	var w: float = _fb.get_string_size(big).x
	draw_string(_fb, Vector2((r.size.x - w) * 0.5, r.size.y * 0.5 + 6.0), big, tc)
	var w2: float = _fs.get_string_size(small).x
	draw_string(_fs, Vector2((r.size.x - w2) * 0.5, r.size.y * 0.5 + 40.0), small, sc)
