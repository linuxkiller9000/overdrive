extends Control
# Dark asphalt backdrop: vertical gradient, tarmac speckle, lane slashes and soft accent glows. No textures.
const S = preload("res://ui/components/ui_style.gd")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	connect("resized", self, "update")

func _draw() -> void:
	var w: float = rect_size.x
	var h: float = rect_size.y
	var top: Color = Color(0.035, 0.035, 0.035)
	var bot: Color = Color(0.079, 0.079, 0.079)
	draw_polygon(PoolVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PoolColorArray([top, top, bot, bot]))
	# accent glows
	for i in range(12):
		var k: float = float(i) / 12.0
		draw_circle(Vector2(w * 0.92, h * 1.02), h * (0.95 - k * 0.8), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.018))
		draw_circle(Vector2(w * 0.05, -h * 0.05), h * (0.8 - k * 0.7), Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.016))
	# tarmac speckle (deterministic)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(int(w * h / 1800.0)):
		var p: Vector2 = Vector2(rng.randf() * w, rng.randf() * h)
		var a: float = rng.randf() * 0.07
		draw_rect(Rect2(p, Vector2(2, 2) * (1.0 + rng.randf())), Color(1, 1, 1, a))
	# diagonal lane slashes, converging toward the lower right
	for i in range(7):
		var x0: float = w * (0.52 + i * 0.12)
		var a2: float = 0.05 - i * 0.004
		draw_colored_polygon(PoolVector2Array([Vector2(x0, h), Vector2(x0 + 70.0, h), Vector2(x0 + 190.0, h * 0.35), Vector2(x0 + 150.0, h * 0.35)]), Color(1, 1, 1, max(a2, 0.01)))
	# top and bottom edge bars
	draw_colored_polygon(S.skew_rect(Rect2(0, 0, w * 0.34, 8), 24.0), S.ORANGE)
	draw_colored_polygon(S.skew_rect(Rect2(w * 0.34 + 10, 0, w * 0.06, 8), 24.0), S.CYAN)
	draw_rect(Rect2(0, h - 4, w, 4), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.5))
