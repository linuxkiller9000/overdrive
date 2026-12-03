extends Reference
# Eight hand-drawn power-up glyphs (pure draw calls, no assets). Each has its own colour and shape.
const COLORS: Dictionary = {
	"homing_triple": Color("#E8761A"), "rapid_bolts": Color("#D4AF37"), "radial_shockwave": Color("#1E5AC8"),
	"leader_strike": Color("#D42A1E"), "mine": Color("#D42A1E"), "shield": Color("#1E5AC8"),
	"repair": Color("#D4AF37"), "boost": Color("#1E5AC8")
}
const NAMES: Dictionary = {
	"homing_triple": "HOMING x3", "rapid_bolts": "RAPID BOLTS", "radial_shockwave": "SHOCKWAVE",
	"leader_strike": "LEADER STRIKE", "mine": "MINE", "shield": "SHIELD", "repair": "REPAIR", "boost": "BOOST"
}
const IDS: Array = ["homing_triple", "rapid_bolts", "radial_shockwave", "leader_strike", "mine", "shield", "repair", "boost"]

static func color_of(id: String) -> Color:
	return COLORS.get(id, Color("#E8761A"))

static func _rot(v: Vector2, a: float) -> Vector2:
	return v.rotated(a)

static func draw(ci: CanvasItem, id: String, c: Vector2, r: float, a: float = 1.0) -> void:
	var col: Color = color_of(id)
	col.a = a
	var dark: Color = Color(0, 0, 0, 0.55 * a)
	var hi: Color = Color(1, 1, 1, 0.85 * a)
	var w: float = max(2.0, r * 0.14)
	match id:
		"homing_triple":
			# three missiles fanning toward a locked ring
			ci.draw_arc(c + Vector2(0, -r * 0.45), r * 0.32, 0, TAU, 20, hi, w * 0.7)
			for k in range(3):
				var ang: float = (k - 1) * 0.42
				var base: Vector2 = c + Vector2((k - 1) * r * 0.55, r * 0.75)
				var tip: Vector2 = base + _rot(Vector2(0, -r * 1.05), ang)
				var side: Vector2 = _rot(Vector2(r * 0.17, 0), ang)
				ci.draw_colored_polygon(PoolVector2Array([tip, base + side, base - side]), col)
				ci.draw_line(base, base + _rot(Vector2(0, r * 0.3), ang), Color(1, 0.8, 0.4, a), w)
		"rapid_bolts":
			# three stacked lightning dashes
			for k in range(3):
				var y: float = c.y + (k - 1) * r * 0.55
				var colk: Color = col if k != 1 else hi
				ci.draw_colored_polygon(PoolVector2Array([Vector2(c.x - r * 0.8, y + r * 0.22), Vector2(c.x + r * 0.25, y - r * 0.24), Vector2(c.x + r * 0.05, y + r * 0.02)]), colk)
				ci.draw_colored_polygon(PoolVector2Array([Vector2(c.x + r * 0.8, y - r * 0.22), Vector2(c.x - r * 0.25, y + r * 0.24), Vector2(c.x - r * 0.05, y - r * 0.02)]), colk)
		"radial_shockwave":
			ci.draw_arc(c, r * 0.28, 0, TAU, 20, hi, w)
			ci.draw_arc(c, r * 0.62, 0, TAU, 28, col, w)
			ci.draw_arc(c, r * 0.95, 0.3, TAU - 0.3, 32, Color(col.r, col.g, col.b, a * 0.6), w)
			for k in range(8):
				var d: Vector2 = Vector2(1, 0).rotated(k * PI / 4.0)
				ci.draw_line(c + d * r * 0.7, c + d * r * 1.0, col, w * 0.8)
		"leader_strike":
			# crosshair with an up arrow (hit the one in front)
			ci.draw_arc(c, r * 0.8, 0, TAU, 28, col, w)
			for k in range(4):
				var d2: Vector2 = Vector2(1, 0).rotated(k * PI * 0.5)
				ci.draw_line(c + d2 * r * 0.55, c + d2 * r * 1.05, col, w)
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(0, -r * 0.5), c + Vector2(r * 0.34, r * 0.02), c + Vector2(r * 0.12, r * 0.02), c + Vector2(r * 0.12, r * 0.5), c + Vector2(-r * 0.12, r * 0.5), c + Vector2(-r * 0.12, r * 0.02), c + Vector2(-r * 0.34, r * 0.02)]), hi)
		"mine":
			for k in range(8):
				var d3: Vector2 = Vector2(1, 0).rotated(k * PI / 4.0)
				ci.draw_line(c + d3 * r * 0.5, c + d3 * r * 1.0, col, w * 1.4)
			ci.draw_circle(c, r * 0.6, dark)
			ci.draw_circle(c, r * 0.52, col)
			ci.draw_circle(c, r * 0.18, Color(1, 0.9, 0.8, a))
		"shield":
			var s: PoolVector2Array = PoolVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.55), c + Vector2(r * 0.75, r * 0.2), c + Vector2(0, r), c + Vector2(-r * 0.75, r * 0.2), c + Vector2(-r * 0.85, -r * 0.55)])
			ci.draw_colored_polygon(s, Color(col.r, col.g, col.b, a * 0.35))
			var sl: PoolVector2Array = PoolVector2Array(s)
			sl.append(s[0])
			ci.draw_polyline(sl, col, w)
			ci.draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), hi, w * 0.7)
		"repair":
			var t: float = r * 0.34
			ci.draw_colored_polygon(PoolVector2Array([c + Vector2(-t, -r), c + Vector2(t, -r), c + Vector2(t, -t), c + Vector2(r, -t), c + Vector2(r, t), c + Vector2(t, t), c + Vector2(t, r), c + Vector2(-t, r), c + Vector2(-t, t), c + Vector2(-r, t), c + Vector2(-r, -t), c + Vector2(-t, -t)]), col)
			ci.draw_circle(c, t * 0.5, Color(1, 1, 1, a * 0.8))
		"boost":
			for k in range(2):
				var y2: float = c.y + r * 0.45 - k * r * 0.8
				ci.draw_colored_polygon(PoolVector2Array([Vector2(c.x, y2 - r * 0.55), Vector2(c.x + r * 0.85, y2 + r * 0.25), Vector2(c.x + r * 0.45, y2 + r * 0.25), Vector2(c.x, y2 - r * 0.2), Vector2(c.x - r * 0.45, y2 + r * 0.25), Vector2(c.x - r * 0.85, y2 + r * 0.25)]), col if k == 0 else hi)
		_:
			ci.draw_circle(c, r * 0.6, col)
