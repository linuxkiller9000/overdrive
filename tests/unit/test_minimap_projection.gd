extends "res://addons/gut/test.gd"
# Minimap projection: a circuit outline has to land inside the widget no matter
# how big or how far from the origin the track is. This is pure maths on a
# Curve3D, so it runs headless without drawing anything.

const MM = preload("res://ui/hud/minimap.gd")

func _loop(start: Vector3, size: float) -> Curve3D:
	var c := Curve3D.new()
	var pts := [
		start + Vector3(0, 0, -60) * size, start + Vector3(60, 0, -60) * size,
		start + Vector3(130, 0, -40) * size, start + Vector3(180, 0, 0) * size,
		start + Vector3(190, 0, 60) * size, start + Vector3(180, 0, 110) * size,
		start + Vector3(130, 0, 130) * size, start + Vector3(60, 0, 130) * size,
		start + Vector3(10, 0, 115) * size, start + Vector3(-30, 0, 60) * size,
		start + Vector3(-25, 0, 10) * size, start + Vector3(0, 0, -60) * size,
	]
	for p in pts:
		c.add_point(p)
	return c

func _check_fits(curve: Curve3D, label: String) -> void:
	var m = MM.new()
	add_child_autoqfree(m)
	m.set_data(curve, [], null)
	m._build()
	assert_gt(float(m._pts.size()), 100.0, "%s: outline sampled" % label)
	assert_gt(m._scale, 0.0, "%s: scale computed" % label)
	var avail: Vector2 = m.rect_min_size - Vector2(m.PAD * 2.0, m.PAD * 2.0)
	var lo: Vector2 = Vector2(1e9, 1e9)
	var hi: Vector2 = Vector2(-1e9, -1e9)
	for p in m._pts:
		var q: Vector2 = m._w2m(p.x, p.y)
		lo = Vector2(min(lo.x, q.x), min(lo.y, q.y))
		hi = Vector2(max(hi.x, q.x), max(hi.y, q.y))
	assert_true(lo.x >= m.PAD - 1.0 and lo.y >= m.PAD - 1.0, "%s: outline stays inside the left/top pad" % label)
	assert_true(hi.x <= m.PAD + avail.x + 1.0 and hi.y <= m.PAD + avail.y + 1.0, "%s: outline stays inside the right/bottom pad" % label)

func test_small_loop_fits() -> void:
	_check_fits(_loop(Vector3.ZERO, 1.0), "small loop at origin")

func test_far_away_loop_fits() -> void:
	_check_fits(_loop(Vector3(4000, 0, -2500), 1.0), "loop 4km from the origin")

func test_huge_loop_fits() -> void:
	_check_fits(_loop(Vector3.ZERO, 12.0), "12x loop")

func test_empty_curve_is_harmless() -> void:
	var m = MM.new()
	add_child_autoqfree(m)
	m.set_data(Curve3D.new(), [], null)
	m._build()
	assert_eq(m._pts.size(), 0, "no outline for an empty curve")
