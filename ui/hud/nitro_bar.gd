extends Control
# Arcade nitro bar: skewed, segmented, glowing. Cyan when charging, orange while burning.
# Blue PERFECT band appears on the bar tip while the window is open (tap again for Perfect Nitro).
# Full bar shows a pulsing "DOUBLE TAP = SHOCKWAVE" tag.
const S = preload("res://ui/components/ui_style.gd")

var car = null
var _flash: float = 0.0
var _gain_txt: String = ""
var _gain_t: float = 0.0
var _f_small: DynamicFont
var _f_big: DynamicFont
var _can_draw: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect_min_size = Vector2(380, 92)
	# the headless server binary has no usable font/raster backend: drawing text there crashes the engine
	_can_draw = VisualServer.get_video_adapter_name() != ""
	if _can_draw:
		_f_small = S.font(22)
		_f_big = S.font(26)
	Events.connect("nitro_state_changed", self, "_on_state")
	Events.connect("nitro_gain", self, "_on_gain")

func _on_state(c, st: int) -> void:
	if c == car and st == NitroSystem.State.PERFECT:
		_flash = 1.0

func _on_gain(c, amount: float, reason: String) -> void:
	if c == car:
		_gain_txt = "+%d %s" % [int(round(amount)), reason]
		_gain_t = 1.2

func _process(d: float) -> void:
	_flash = max(0.0, _flash - d * 2.5)
	_gain_t = max(0.0, _gain_t - d)
	update()

func _draw() -> void:
	if not _can_draw or car == null or car.nitro == null:
		return
	var n = car.nitro
	var r: float = n.ratio()
	var burning: bool = n.state != 0
	var pulse: float = 0.6 + 0.4 * sin(OS.get_ticks_msec() * 0.012)
	var bar: Rect2 = Rect2(0, 44, rect_size.x, 30)
	var sk: float = 16.0
	var col: Color = S.CYAN
	if n.state == 1:
		col = S.ORANGE_HOT
	elif n.state == 2:
		col = Color(0.55, 0.8, 1.0)
	elif n.state == 3:
		col = Color(1, 1, 1)
	# title row
	draw_string(_f_big, Vector2(0, 30), "NITRO", S.TEXT)
	var pct: String = "%d%%" % int(round(r * 100.0))
	draw_string(_f_big, Vector2(rect_size.x - _f_big.get_string_size(pct).x, 30), pct, col)
	if _gain_t > 0.0:
		var a: float = clamp(_gain_t / 0.4, 0.0, 1.0)
		draw_string(_f_small, Vector2(88, 29), _gain_txt, Color(S.GREEN.r, S.GREEN.g, S.GREEN.b, a))
	# glow behind when burning
	if burning:
		draw_colored_polygon(S.skew_rect(Rect2(bar.position - Vector2(6, 6), bar.size + Vector2(12, 12)), sk), Color(col.r, col.g, col.b, 0.16 * (0.7 + pulse * 0.3)))
	draw_colored_polygon(S.skew_rect(bar, sk), Color(0.029, 0.029, 0.029, 0.30))
	# fill: clipped parallelogram, drawn as slices so the skew stays straight
	var fw: float = (bar.size.x - sk) * r
	if fw > 1.0:
		var x0: float = bar.position.x
		draw_colored_polygon(PoolVector2Array([
			Vector2(x0 + sk, bar.position.y + 3), Vector2(x0 + sk + fw, bar.position.y + 3),
			Vector2(x0 + fw, bar.end.y - 3), Vector2(x0, bar.end.y - 3)]), Color(col.r, col.g, col.b, 0.95))
		draw_colored_polygon(PoolVector2Array([
			Vector2(x0 + sk, bar.position.y + 3), Vector2(x0 + sk + fw, bar.position.y + 3),
			Vector2(x0 + sk + fw - 4, bar.position.y + 12), Vector2(x0 + sk - 4, bar.position.y + 12)]), Color(1, 1, 1, 0.22))
	# segment ticks
	for i in range(1, 10):
		var tx: float = bar.position.x + (bar.size.x - sk) * i / 10.0
		draw_line(Vector2(tx + sk * 0.5, bar.position.y + 3), Vector2(tx + sk * 0.5 - 2, bar.end.y - 3), Color(0, 0, 0, 0.55), 2.0)
	# perfect window band at the bar tip
	if n.is_in_perfect_window():
		var cx: float = bar.position.x + sk + fw
		var band: Rect2 = Rect2(cx - 34, bar.position.y - 6, 52, bar.size.y + 12)
		var pc: Color = Color(0.118, 0.353, 0.784)
		draw_colored_polygon(S.skew_rect(band, 10.0), Color(pc.r, pc.g, pc.b, 0.35 + 0.35 * pulse))
		draw_polyline(PoolVector2Array(S.skew_rect(band, 10.0) + PoolVector2Array([S.skew_rect(band, 10.0)[0]])), Color(0.9098, 0.46275, 0.10196), 3.0)
		var t: String = "TAP!"
		draw_string(_f_big, Vector2(cx - 22, bar.end.y + 28), t, Color(0.9098, 0.46275, 0.10196))
	elif r >= 0.98 and n.state == 0:
		var t2: String = "DOUBLE TAP = SHOCKWAVE"
		draw_string(_f_small, Vector2(0, bar.end.y + 24), t2, Color(1, 1, 1, 0.5 + 0.5 * pulse))
	elif n.state == 2:
		draw_string(_f_small, Vector2(0, bar.end.y + 24), "PERFECT NITRO", Color(0.9098, 0.46275, 0.10196))
	elif n.state == 3:
		draw_string(_f_small, Vector2(0, bar.end.y + 24), "SHOCKWAVE", Color(1, 1, 1))
	if _flash > 0.0:
		draw_colored_polygon(S.skew_rect(bar, sk), Color(0.6, 0.85, 1.0, _flash * 0.6))
	var oc: Color = col if (burning or r >= 0.98) else Color(0.337, 0.337, 0.337, 0.9)
	var p: PoolVector2Array = S.skew_rect(bar, sk)
	draw_polyline(p + PoolVector2Array([p[0]]), oc, 2.0)
