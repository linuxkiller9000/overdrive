extends Control
# Arcade hull pips: a row of glowing dots. Lit dots = remaining hull, the last few glow red.

const COUNT: int = 10
const RED_PIPS: int = 3
var hull: float = 100.0

func _ready() -> void:
	rect_min_size = Vector2(COUNT * 30.0, 30.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hull(h: float) -> void:
	hull = clamp(h, 0.0, 100.0)

func _process(_d: float) -> void:
	update()

func _draw() -> void:
	var lit: int = int(ceil(hull / 100.0 * COUNT - 0.001))
	if hull > 0.0 and lit < 1:
		lit = 1
	var red: bool = lit <= RED_PIPS and lit > 0
	var pulse: float = 0.75 + 0.25 * sin(OS.get_ticks_msec() * 0.012)
	for i in range(COUNT):
		var c: Vector2 = Vector2(15.0 + i * 30.0, 15.0)
		var on: bool = i < lit
		if on:
			var col: Color = Color("#FF3B2F") if i < lit and lit <= RED_PIPS else Color("#4DFF7A")
			var k: float = pulse if red else 1.0
			draw_circle(c, 14.0, Color(col.r, col.g, col.b, 0.10 * k))
			draw_circle(c, 11.5, Color(col.r, col.g, col.b, 0.20 * k))
			draw_circle(c, 9.0, Color(col.r, col.g, col.b, 0.95))
			draw_circle(c, 4.5, Color(1, 1, 1, 0.45 * k))
		else:
			draw_circle(c, 8.0, Color(0.02, 0.03, 0.04, 0.8))
			draw_circle(c, 6.0, Color(0.09, 0.11, 0.14, 0.9))
