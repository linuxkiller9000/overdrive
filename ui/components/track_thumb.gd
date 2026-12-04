extends Control
# Top-down map preview of a track, drawn from its racing line
# (data/track_lines/<id>.json, written by tools/track_line_gen_node.gd).
# Palette only: dark card, gold line, white start marker. No textures, no track
# scene instancing, so it costs nothing to show in a menu.

const S = preload("res://ui/components/ui_style.gd")
const GOLD: Color = Color("#D4AF37")

var points: Array = []   # Vector2(x, z) in track space
var track_id: String = ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func load_track(id: String) -> void:
	track_id = id
	points = []
	var path: String = "res://data/track_lines/%s.json" % id
	var f: File = File.new()
	if f.file_exists(path):
		if f.open(path, File.READ) == OK:
			var data = JSON.parse(f.get_as_text())
			f.close()
			if data.error == OK and data.result is Dictionary:
				for p in data.result.get("points", []):
					if p is Array and p.size() >= 2:
						points.append(Vector2(float(p[0]), float(p[1])))
	update()

func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, rect_size)
	draw_rect(r, Color(0.05, 0.055, 0.065, 0.9), true)
	draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.35), false, 2.0)
	if points.size() < 3:
		var f: DynamicFont = S.font(18, false)
		draw_string(f, Vector2(14, r.size.y * 0.5), "NO MAP DATA", S.MUTED)
		return
	var minv: Vector2 = points[0]
	var maxv: Vector2 = points[0]
	for p in points:
		minv.x = min(minv.x, p.x); minv.y = min(minv.y, p.y)
		maxv.x = max(maxv.x, p.x); maxv.y = max(maxv.y, p.y)
	var span: Vector2 = maxv - minv
	var biggest: float = max(span.x, span.y)
	if biggest < 1.0:
		return
	var pad: float = 16.0
	var k: float = (min(r.size.x, r.size.y) - pad * 2.0) / biggest
	var centre: Vector2 = (minv + maxv) * 0.5
	var pts: PoolVector2Array = PoolVector2Array()
	for p in points:
		pts.append(r.size * 0.5 + (p - centre) * k)
	pts.append(pts[0])
	if OS.get_environment("THUMB_DEBUG") != "":
		print("[thumb] ", track_id, " n=", points.size(), " rect=", rect_size, " k=", k, " first=", pts[0], " mid=", pts[int(pts.size() / 2)])
	draw_polyline(pts, Color(GOLD.r, GOLD.g, GOLD.b, 0.95), 3.0, true)
	draw_circle(pts[0], 5.0, S.TEXT)
	draw_circle(pts[0], 2.5, Color(0.05, 0.055, 0.065, 1.0))
