extends Control
# Small "patch available" card for the main menu. It never blocks play: if the
# check fails or there is nothing new it stays hidden.

const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")

const W: float = 400.0
const H: float = 196.0

var _head: Label
var _line: Label
var _note: Label
var _btn: Button
var _dlg: ConfirmationDialog

func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	margin_left = -W - 48.0
	margin_right = -48.0
	margin_top = 44.0
	margin_bottom = 44.0 + H
	rect_min_size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_PASS

	_head = _mk(S.font(20), S.ORANGE_HOT, Vector2(30, 18), Vector2(W - 60, 28))
	_head.text = "PATCH AVAILABLE"
	_line = _mk(S.font(34), S.TEXT, Vector2(30, 48), Vector2(W - 60, 42))
	_note = _mk(S.font(17), S.MUTED, Vector2(30, 92), Vector2(W - 60, 50))
	_note.autowrap = true
	_btn = Act.new()
	_btn.setup("DOWNLOAD", "primary")
	_btn.rect_min_size = Vector2(212, 56)
	_btn.rect_position = Vector2(W - 30.0 - 212.0, H - 26.0 - 56.0)
	_btn.rect_size = Vector2(212, 56)
	_btn.connect("pressed", self, "_on_pressed")
	add_child(_btn)

	_dlg = ConfirmationDialog.new()
	_dlg.dialog_text = ""
	_dlg.connect("confirmed", self, "_on_confirmed")
	add_child(_dlg)

	Updater.connect("changed", self, "_refresh")
	_refresh()
	Updater.check_for_update()

func _mk(f: DynamicFont, c: Color, pos: Vector2, size: Vector2) -> Label:
	var l: Label = Label.new()
	l.add_font_override("font", f)
	l.add_color_override("font_color", c)
	l.rect_position = pos
	l.rect_size = size
	add_child(l)
	return l

func _refresh() -> void:
	var st: String = Updater.state
	visible = st != "idle" and st != "current"
	match st:
		"checking":
			_head.text = "CHECKING FOR PATCH"
			_line.text = ""
			_note.text = ""
			_btn.visible = false
		"ready":
			_head.text = "PATCH AVAILABLE"
			_line.text = Updater.available_tag
			_note.text = "%s  -  no reinstall, saved data kept" % Updater.human_size(Updater.available_bytes)
			_btn.visible = true
			_btn.disabled = false
			_btn.label = "DOWNLOAD"
			_btn.update()
		"downloading":
			_head.text = "DOWNLOADING PATCH"
			_line.text = "%d%%" % int(round(Updater.progress * 100.0))
			_note.text = Updater.human_size(Updater.available_bytes)
			_btn.visible = false
		"downloaded":
			_head.text = "PATCH READY"
			_line.text = Updater.installed_tag if Updater.installed_tag != "" else Updater.available_tag
			_note.text = "Close and reopen OVERDRIVE to apply it."
			_btn.visible = false
		"current":
			_head.text = "UP TO DATE"
			_line.text = Updater.installed_tag
			_note.text = "Patch applied."
			_btn.visible = false
		"failed":
			_head.text = "UPDATE CHECK FAILED"
			_line.text = ""
			_note.text = Updater.message
			_btn.visible = true
			_btn.label = "RETRY"
			_btn.update()
	update()

func _on_pressed() -> void:
	if Updater.state == "failed":
		Updater.check_for_update()
		return
	_dlg.dialog_text = "Download the %s patch for %s?\n\nSaved progress and settings are kept. Nothing is replaced until you reopen the game." % [
		Updater.human_size(Updater.available_bytes), Updater.available_tag]
	_dlg.popup_centered(Vector2(620, 260))

func _on_confirmed() -> void:
	Updater.download()

func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, rect_size)
	draw_colored_polygon(S.skew_rect(r, 22.0), Color(S.CARD.r, S.CARD.g, S.CARD.b, 0.92))
	var poly: PoolVector2Array = S.skew_rect(Rect2(0, 0, rect_size.x, rect_size.y), 22.0)
	draw_polyline(PoolVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), S.ORANGE_HOT, 2.0)
	# thin progress rule along the bottom edge, only while downloading
	if Updater.state == "downloading":
		var y: float = rect_size.y - 8.0
		draw_rect(Rect2(24, y, rect_size.x - 48, 4), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(24, y, (rect_size.x - 48) * Updater.progress, 4), S.ORANGE_HOT)
