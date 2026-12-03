extends Control
# Drawn minimap: the whole circuit as a north-up outline, cars as dots. No viewport, cheap on GLES2.
const S = preload("res://ui/components/ui_style.gd")

var curve: Curve3D = null
var racers: Array = []
var player = null
var _pts: PoolVector2Array = PoolVector2Array()
var _min: Vector2 = Vector2.ZERO
var _scale: float = 1.0
var _off: Vector2 = Vector2.ZERO
var _built_for: Curve3D = null
var _can_draw: bool = false
const PAD: float = 36.0
const R: float = 125.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect_min_size = Vector2(250, 250)
	_can_draw = VisualServer.get_video_adapter_name() != ""

func set_data(c: Curve3D, r: Array, p) -> void:
	curve = c
	racers = r
	player = p

func _build() -> void:
	_built_for = curve
	_pts = PoolVector2Array()
	if curve == null or curve.get_baked_length() < 10.0:
		return
	var n: int = 220
	var clen: float = curve.get_baked_length()
	var lo: Vector2 = Vector2(1e9, 1e9)
	var hi: Vector2 = Vector2(-1e9, -1e9)
	for i in range(n + 1):
		var p: Vector3 = curve.interpolate_baked(clen * float(i) / float(n), true)
		var v: Vector2 = Vector2(p.x, p.z)
		_pts.append(v)
		lo = Vector2(min(lo.x, v.x), min(lo.y, v.y))
		hi = Vector2(max(hi.x, v.x), max(hi.y, v.y))
	var span: Vector2 = hi - lo
	var avail: Vector2 = rect_min_size - Vector2(PAD * 2.0, PAD * 2.0)
	_scale = min(avail.x / max(1.0, span.x), avail.y / max(1.0, span.y))
	_min = lo
	_off = Vector2(PAD, PAD) + (avail - span * _scale) * 0.5

func _w2m(x: float, z: float) -> Vector2:
	return (Vector2(x, z) - _min) * _scale + _off

func _process(_d: float) -> void:
	update()

func _draw() -> void:
	if not _can_draw:
		return
	if curve != _built_for:
		_build()
	var ctr: Vector2 = Vector2(R, R)
	var tt: float = OS.get_ticks_msec() * 0.001
	draw_circle(ctr, R, Color(0.044, 0.044, 0.044, 0.22))
	for gi in range(3):
		draw_arc(ctr, R + 3.0 + gi * 3.0, 0, TAU, 48, Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.10 - gi * 0.03), 4.0)
	draw_arc(ctr, R, 0, TAU, 64, Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.95), 3.0)
	# rotating sweep tick, keeps the map feeling live
	var sa: float = tt * 1.4
	draw_arc(ctr, R - 6.0, sa, sa + 0.55, 10, Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.55), 5.0)
	if _pts.size() < 3:
		return
	var line: PoolVector2Array = PoolVector2Array()
	for p in _pts:
		line.append((p - _min) * _scale + _off)
	draw_polyline(line, Color(0, 0, 0, 0.8), 9.0)
	draw_polyline(line, Color(0.657, 0.657, 0.657, 0.95), 5.0)
	# start/finish tick
	draw_circle(line[0], 5.0, Color(1, 1, 1, 0.9))
	for c in racers:
		if c == null or not is_instance_valid(c) or c == player:
			continue
		var m: Vector2 = _w2m(c.global_transform.origin.x, c.global_transform.origin.z)
		if c.is_wrecked:
			draw_line(m + Vector2(-4, -4), m + Vector2(4, 4), Color(0.5, 0.5, 0.5), 2.0)
			draw_line(m + Vector2(-4, 4), m + Vector2(4, -4), Color(0.5, 0.5, 0.5), 2.0)
		else:
			draw_circle(m, 6.0, Color(0, 0, 0, 0.8))
			draw_circle(m, 4.5, S.CYAN)
	if player != null and is_instance_valid(player):
		var pm: Vector2 = _w2m(player.global_transform.origin.x, player.global_transform.origin.z)
		var f: Vector3 = -player.global_transform.basis.z
		var dir: Vector2 = Vector2(f.x, f.z).normalized()
		var side: Vector2 = Vector2(-dir.y, dir.x)
		draw_circle(pm, 12.0 + 4.0 * sin(tt * 5.0), Color(S.ORANGE.r, S.ORANGE.g, S.ORANGE.b, 0.25))
		draw_colored_polygon(PoolVector2Array([pm + dir * 11.0, pm - dir * 7.0 + side * 7.0, pm - dir * 3.0, pm - dir * 7.0 - side * 7.0]), S.ORANGE_HOT)
