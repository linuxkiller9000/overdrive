class_name StatBar
extends Control
# Skewed arcade stat bar: blue fill for the current value, gold ghost for the
# next stage. Palette only.

const S = preload("res://ui/components/ui_style.gd")

export(String) var stat_label: String = "TOP SPEED"
var current_val: float = 50.0
var preview_val: float = 50.0

var _title: Label
var _bg: ColorRect
var _preview: ColorRect
var _fill: ColorRect
var _val_lbl: Label

func _ready() -> void:
	rect_min_size = Vector2(900, 64)
	_title = Label.new()
	_title.text = stat_label
	_title.add_font_override("font", S.font(30))
	_title.add_color_override("font_color", S.TEXT)
	_title.rect_position = Vector2(0, 10)
	_title.rect_size = Vector2(280, 44)
	add_child(_title)

	_bg = ColorRect.new()
	_bg.color = Color(0.08, 0.08, 0.1, 0.9)
	_bg.rect_position = Vector2(300, 16)
	_bg.rect_size = Vector2(420, 30)
	add_child(_bg)

	_preview = ColorRect.new()
	_preview.color = Color(0.831, 0.686, 0.216, 0.45)
	_preview.rect_position = Vector2(300, 16)
	_preview.rect_size = Vector2(0, 30)
	add_child(_preview)

	_fill = ColorRect.new()
	_fill.color = S.CYAN
	_fill.rect_position = Vector2(300, 16)
	_fill.rect_size = Vector2(0, 30)
	add_child(_fill)

	_val_lbl = Label.new()
	_val_lbl.add_font_override("font", S.font(30))
	_val_lbl.add_color_override("font_color", S.MUTED)
	_val_lbl.rect_position = Vector2(748, 10)
	_val_lbl.rect_size = Vector2(150, 44)
	add_child(_val_lbl)

func set_values(val: float, ghost_next: float) -> void:
	current_val = clamp(val, 0.0, 100.0)
	preview_val = clamp(ghost_next, 0.0, 100.0)
	_val_lbl.text = "%d > %d" % [int(round(current_val)), int(round(preview_val))]
	var t: SceneTreeTween = create_tween()
	t.tween_property(_fill, "rect_size:x", 420.0 * (current_val / 100.0), 0.25).set_trans(Tween.TRANS_QUART)
	t.parallel().tween_property(_preview, "rect_size:x", 420.0 * (preview_val / 100.0), 0.25).set_trans(Tween.TRANS_QUART)
