extends Reference
# Shared arcade menu style: colours, fonts, icons. Matches the HUD (orange accent, cyan secondary, green glow for "on").

const ORANGE: Color = Color("#E8761A")
const ORANGE_HOT: Color = Color("#D4AF37")
# Palette blue. This was #00E5FF neon cyan, which came from the previous style guide and
# is not one of the six colours (gold, black, white, red, orange, blue).
const CYAN: Color = Color("#1E5AC8")
const GREEN: Color = Color("#D4AF37")
const RED: Color = Color("#D42A1E")
const TEXT: Color = Color("#F2F2F2")
const MUTED: Color = Color(0.949, 0.949, 0.949, 0.55)
const CARD: Color = Color(0.065, 0.065, 0.065, 0.84)
const CARD_HOT: Color = Color(0.122, 0.122, 0.122, 0.92)

static func font(size: int, italic: bool = true) -> DynamicFont:
	var f: DynamicFont = DynamicFont.new()
	var path: String = "res://fonts/Exo2-BoldItalic.ttf" if italic else "res://fonts/Rajdhani-Bold.ttf"
	if not ResourceLoader.exists(path):
		path = "res://fonts/LiberationSansNarrow-BoldItalic.ttf" if italic else "res://fonts/LiberationSansNarrow-Bold.ttf"
	f.font_data = load(path)
	f.size = size
	f.use_filter = true
	return f

# Parallelogram (arcade skew) as 4 points.
static func skew_rect(r: Rect2, skew: float) -> PoolVector2Array:
	return PoolVector2Array([
		Vector2(r.position.x + skew, r.position.y),
		Vector2(r.end.x, r.position.y),
		Vector2(r.end.x - skew, r.end.y),
		Vector2(r.position.x, r.end.y)])

static func icon(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var w: float = 3.0
	match kind:
		"gfx":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.7), Vector2(r * 2.0, r * 1.3)), col, false, w)
			ci.draw_line(c + Vector2(-r * 0.45, r * 0.95), c + Vector2(r * 0.45, r * 0.95), col, w)
			ci.draw_line(c + Vector2(0, r * 0.6), c + Vector2(0, r * 0.95), col, w)
		"vsync":
			ci.draw_arc(c, r * 0.85, -2.6, -0.3, 16, col, w)
			ci.draw_arc(c, r * 0.85, 0.55, 2.85, 16, col, w)
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(r * 0.95, -r * 0.55), c + Vector2(r * 0.35, -r * 0.45), c + Vector2(r * 0.85, r * 0.05)]), col)
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(-r * 0.95, r * 0.55), c + Vector2(-r * 0.35, r * 0.45), c + Vector2(-r * 0.85, -r * 0.05)]), col)
		"blur":
			ci.draw_arc(c + Vector2(r * 0.25, 0), r * 0.55, 0, TAU, 24, col, w)
			ci.draw_line(c + Vector2(-r, -r * 0.45), c + Vector2(-r * 0.45, -r * 0.45), col, w)
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(-r * 0.6, 0), col, w)
			ci.draw_line(c + Vector2(-r, r * 0.45), c + Vector2(-r * 0.45, r * 0.45), col, w)
		"shake":
			ci.draw_polyline(PoolVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.6, -r * 0.7), c + Vector2(-r * 0.2, r * 0.7), c + Vector2(r * 0.2, -r * 0.7), c + Vector2(r * 0.6, r * 0.7), c + Vector2(r, 0)]), col, w)
		"assist":
			ci.draw_arc(c, r * 0.95, 0, TAU, 28, col, w)
			ci.draw_line(c + Vector2(-r * 0.95, 0), c + Vector2(r * 0.95, 0), col, w)
			ci.draw_line(c, c + Vector2(0, r * 0.95), col, w)
		"respawn":
			ci.draw_arc(c, r * 0.8, 0.6, TAU - 0.5, 24, col, w)
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(r * 0.95, -r * 0.1), c + Vector2(r * 0.35, -r * 0.2), c + Vector2(r * 0.75, r * 0.5)]), col)
			ci.draw_circle(c, r * 0.18, col)
		"debug":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.85, -r * 0.3), Vector2(r * 0.5, r * 0.6)), col)
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(-r * 0.35, -r * 0.3), c + Vector2(r * 0.1, -r * 0.85), c + Vector2(r * 0.1, r * 0.85), c + Vector2(-r * 0.35, r * 0.3)]), col)
			ci.draw_arc(c + Vector2(r * 0.1, 0), r * 0.55, -0.9, 0.9, 12, col, w)
			ci.draw_arc(c + Vector2(r * 0.1, 0), r * 0.95, -0.9, 0.9, 16, col, w)
		"pad":
			ci.draw_arc(c + Vector2(-r * 0.45, 0), r * 0.6, 0, TAU, 20, col, w)
			ci.draw_arc(c + Vector2(r * 0.45, 0), r * 0.6, 0, TAU, 20, col, w)
			ci.draw_line(c + Vector2(-r * 0.45, -r * 0.6), c + Vector2(r * 0.45, -r * 0.6), col, w)
			ci.draw_line(c + Vector2(-r * 0.45, r * 0.6), c + Vector2(r * 0.45, r * 0.6), col, w)
			ci.draw_line(c + Vector2(-r * 0.6, 0), c + Vector2(-r * 0.2, 0), col, w)
			ci.draw_circle(c + Vector2(r * 0.55, 0), r * 0.13, col)

# Floating HUD text: no backplate, a dark outline and soft shadow keep it readable over any scene.
static func glow_font(size: int, italic: bool = true, outline: Color = Color(0, 0, 0, 0.75)) -> DynamicFont:
	var f: DynamicFont = font(size, italic)
	f.outline_size = max(2, int(size / 14))
	f.outline_color = outline
	return f

static func float_label(l: Label, size: int, col: Color, italic: bool = true) -> void:
	l.add_font_override("font", glow_font(size, italic))
	l.add_color_override("font_color", col)
	l.add_color_override("font_color_shadow", Color(col.r, col.g, col.b, 0.35))
	l.add_constant_override("shadow_offset_x", 0)
	l.add_constant_override("shadow_offset_y", 3)
