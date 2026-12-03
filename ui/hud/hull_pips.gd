extends Control
# Arcade hull pips: a row of glowing dots. One pip is 10 hp, so tougher cars show more pips.
# Lit pips = remaining hull, the last ~30 percent glow red and pulse.

const PITCH: float = 30.0
var hull: float = 100.0
var max_hull: float = 100.0
var count: int = 10

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hull(h: float, m: float) -> void:
	hull = clamp(h, 0.0, m)
	max_hull = max(1.0, m)
	var c: int = int(clamp(round(max_hull / 10.0), 5, 18))
	if c != count:
		count = c
		margin_left = -count * PITCH * 0.5
		margin_right = count * PITCH * 0.5

func _process(_d: float) -> void:
	update()

func _draw() -> void:
	var lit: int = int(ceil(hull / max_hull * count - 0.001))
	if hull > 0.0 and lit < 1:
		lit = 1
	var red_pips: int = int(ceil(count * 0.3))
	var red: bool = lit <= red_pips and lit > 0
	var pulse: float = 0.75 + 0.25 * sin(OS.get_ticks_msec() * 0.012)
	for i in range(count):
		var c: Vector2 = Vector2(PITCH * 0.5 + i * PITCH, 15.0)
		if i < lit:
			var col: Color = Color("#D42A1E") if red else Color("#D4AF37")
			var k: float = pulse if red else 1.0
			draw_circle(c, 14.0, Color(col.r, col.g, col.b, 0.10 * k))
			draw_circle(c, 11.5, Color(col.r, col.g, col.b, 0.20 * k))
			draw_circle(c, 9.0, Color(col.r, col.g, col.b, 0.95))
			draw_circle(c, 4.5, Color(1, 1, 1, 0.45 * k))
		else:
			draw_circle(c, 8.0, Color(0.028, 0.028, 0.028, 0.8))
			draw_circle(c, 6.0, Color(0.107, 0.107, 0.107, 0.9))
