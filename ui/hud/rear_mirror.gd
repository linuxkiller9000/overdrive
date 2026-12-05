extends Control
# Rear-view mirror, Blur style: floats top centre, no backplate. Medium/High: live rear camera in a small
# Viewport (shares the main 3D world). Low, or no GPU: framed dark glass with no live image.
const S = preload("res://ui/components/ui_style.gd")
const W: float = 560.0
const H: float = 118.0

var car = null
var live: bool = false
var _vp: Viewport = null
var _cam: Camera = null
var _can_draw: bool = false
var _shape: PoolVector2Array = PoolVector2Array()
var _uv: PoolVector2Array = PoolVector2Array()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect_min_size = Vector2(W, H)
	_can_draw = VisualServer.get_video_adapter_name() != ""
	# Live at every preset: the fallback glass reads as a broken black panel in
	# daylight, and default quality is LOW, so almost nobody ever saw the mirror.
	# Cost is one 512x108 world render per frame the mirror is on screen.
	live = _can_draw
	# rounded, slightly pinched mirror outline
	var pts: Array = []
	var r: float = 34.0
	var cs: Array = [Vector2(r, r), Vector2(W - r, r), Vector2(W - r, H - r), Vector2(r, H - r)]
	var starts: Array = [PI, PI * 1.5, 0.0, PI * 0.5]
	for k in range(4):
		for i in range(9):
			var a: float = starts[k] + float(i) / 8.0 * PI * 0.5
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	for p in pts:
		_shape.append(p)
		_uv.append(Vector2(1.0 - p.x / W, p.y / H))   # u flipped: a mirror reverses left and right
	if live:
		_vp = Viewport.new()
		_vp.size = Vector2(512, 108)
		_vp.render_target_update_mode = Viewport.UPDATE_ALWAYS
		_vp.render_target_v_flip = true
		_vp.msaa = Viewport.MSAA_DISABLED
		_vp.shadow_atlas_size = 0
		_vp.transparent_bg = false
		add_child(_vp)
		_cam = Camera.new()
		_cam.fov = 62.0
		_cam.far = 620.0
		_cam.keep_aspect = Camera.KEEP_HEIGHT
		_vp.add_child(_cam)
		_cam.current = true

func _process(_d: float) -> void:
	if live and car != null and is_instance_valid(car) and _cam != null:
		var b: Basis = car.global_transform.basis * Basis(Vector3.UP, PI)
		_cam.global_transform = Transform(b, car.global_transform.origin + car.global_transform.basis.xform(Vector3(0, 1.35, 1.6)))
	update()

func _draw() -> void:
	if not _can_draw or _shape.size() < 3:
		return
	var t: float = OS.get_ticks_msec() * 0.001
	# soft glow halo (no solid plate)
	for i in range(4):
		var k: float = float(i)
		var grow: PoolVector2Array = PoolVector2Array()
		var c: Vector2 = Vector2(W, H) * 0.5
		for p in _shape:
			grow.append(c + (p - c) * (1.0 + 0.012 * (k + 1.0)) )
		draw_polyline(grow, Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.10 - k * 0.02), 6.0 + k * 3.0)
	if live:
		draw_polygon(_shape, PoolColorArray([Color(1, 1, 1, 0.97)]), _uv, _vp.get_texture())
	else:
		# No live camera at this quality: a tinted glass surface, not an empty hole.
		draw_colored_polygon(_shape, Color(0.033, 0.033, 0.033, 0.95))
		draw_line(Vector2(56, H * 0.58), Vector2(W - 56, H * 0.58), Color(0.45, 0.45, 0.45, 0.35), 2.0)
		draw_line(Vector2(56, H * 0.58), Vector2(W - 56, H * 0.58), Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.10), 10.0)
		var y: float = fmod(t * 30.0, H)
		draw_line(Vector2(40, y), Vector2(W - 40, y), Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.05), 10.0)
	var ring: PoolVector2Array = PoolVector2Array(_shape)
	ring.append(_shape[0])
	draw_polyline(ring, Color(0.044, 0.044, 0.044, 0.9), 8.0)
	draw_polyline(ring, Color(S.CYAN.r, S.CYAN.g, S.CYAN.b, 0.95), 3.0)
	# glass highlight streak
	draw_colored_polygon(PoolVector2Array([Vector2(60, 8), Vector2(170, 8), Vector2(120, 40), Vector2(40, 40)]), Color(1, 1, 1, 0.05))
