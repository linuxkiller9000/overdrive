extends Control
# Three diamonds: filled for stars earned. Drawn, so it scales cleanly.

const S = preload("res://ui/components/ui_style.gd")
var stars: int = 0
var size_px: float = 26.0
var gap: float = 56.0

func set_stars(n: int) -> void:
	stars = int(clamp(n, 0, 3))
	rect_min_size = Vector2(gap * 3.0, size_px * 2.4)
	update()

func _draw() -> void:
	for i in range(3):
		var c: Vector2 = Vector2(gap * (float(i) + 0.5), size_px * 1.2)
		var p: PoolVector2Array = PoolVector2Array([
			c + Vector2(0, -size_px), c + Vector2(size_px, 0), c + Vector2(0, size_px), c + Vector2(-size_px, 0)])
		if i < stars:
			draw_colored_polygon(p, S.ORANGE)
		else:
			draw_polyline(PoolVector2Array([p[0], p[1], p[2], p[3], p[0]]), Color(0.45, 0.45, 0.45), 3.0)
