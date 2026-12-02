extends Control
# Incoming-threat warning: a pulsing red chevron at the screen edge toward each projectile that is homing on the player,
# plus an INCOMING tag and a warning sound when a new one appears.
const S = preload("res://ui/components/ui_style.gd")

var car = null
var _threats: Array = []   # [{dir: Vector2, dist: float}]
var _known: Dictionary = {}
var _f: DynamicFont = null
var _can_draw: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_can_draw = VisualServer.get_video_adapter_name() != ""
	if _can_draw:
		_f = S.font(34)

func _process(_d: float) -> void:
	_threats.clear()
	var seen: Dictionary = {}
	if car != null and is_instance_valid(car) and car.get_parent() != null and not car.is_wrecked:
		var inv = car.get("inventory")
		var shielded: bool = inv != null and inv.shield_timer > 0.0
		for n in car.get_parent().get_children():
			if not (n is CombatProjectile) or n.target_car != car or n.owner_car == car or n.powerup_id == "mine":
				continue
			var rel: Vector3 = car.global_transform.xform_inv(n.global_transform.origin)
			# screen direction: +x right, forward (-z) is up on screen
			var d: Vector2 = Vector2(rel.x, rel.z)
			if d.length() < 0.1:
				continue
			_threats.append({"dir": d.normalized(), "dist": d.length(), "shield": shielded})
			seen[n.get_instance_id()] = true
			if not _known.has(n.get_instance_id()):
				_known[n.get_instance_id()] = true
				if car.v_audio != null:
					car.v_audio.play_oneshot("res://audio/sfx/threat_warn.wav")
	for k in _known.keys():
		if not seen.has(k):
			_known.erase(k)
	update()

func _draw() -> void:
	if not _can_draw or _threats.empty():
		return
	var pulse: float = 0.55 + 0.45 * sin(OS.get_ticks_msec() * 0.02)
	var c: Vector2 = rect_size * 0.5
	var rad: Vector2 = Vector2(rect_size.x * 0.30, rect_size.y * 0.30)
	for t in _threats:
		var dir: Vector2 = t["dir"]
		var p: Vector2 = c + Vector2(dir.x * rad.x, dir.y * rad.y)
		var side: Vector2 = Vector2(-dir.y, dir.x)
		var col: Color = Color(1.0, 0.23, 0.18, pulse)
		var sc: float = clamp(1.6 - float(t["dist"]) / 60.0, 0.8, 1.5)
		draw_colored_polygon(PoolVector2Array([p + dir * 30.0 * sc, p - dir * 14.0 * sc + side * 26.0 * sc, p - dir * 2.0 * sc, p - dir * 14.0 * sc - side * 26.0 * sc]), col)
		draw_colored_polygon(PoolVector2Array([p + dir * 18.0 * sc, p - dir * 8.0 * sc + side * 14.0 * sc, p - dir * 8.0 * sc - side * 14.0 * sc]), Color(1, 0.8, 0.75, pulse))
	var txt: String = "INCOMING"
	var w: float = _f.get_string_size(txt).x
	draw_string(_f, Vector2(c.x - w * 0.5, rect_size.y * 0.2), txt, Color(1.0, 0.23, 0.18, pulse))
