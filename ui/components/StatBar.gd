class_name StatBar
extends Control

export(String) var stat_label: String = "TOP SPEED"
var current_val: float = 50.0
var preview_val: float = 50.0

var _title: Label
var _bg: ColorRect
var _preview: ColorRect
var _fill: ColorRect
var _val_lbl: Label

func _ready() -> void:
	rect_min_size = Vector2(460, 34)
	_title = Label.new()
	_title.text = stat_label
	_title.rect_position = Vector2(0, 0)
	add_child(_title)

	_bg = ColorRect.new()
	_bg.color = Color(0.07, 0.10, 0.18, 0.9)
	_bg.rect_position = Vector2(150, 6)
	_bg.rect_size = Vector2(240, 18)
	add_child(_bg)

	_preview = ColorRect.new()
	_preview.color = Color(0.24, 0.86, 0.52, 0.45)
	_preview.rect_position = Vector2(150, 6)
	_preview.rect_size = Vector2(0, 18)
	add_child(_preview)

	_fill = ColorRect.new()
	_fill.color = Color("#00E5FF")
	_fill.rect_position = Vector2(150, 6)
	_fill.rect_size = Vector2(0, 18)
	add_child(_fill)

	_val_lbl = Label.new()
	_val_lbl.rect_position = Vector2(400, 0)
	add_child(_val_lbl)

func set_values(val: float, ghost_next: float) -> void:
	current_val = clamp(val, 0.0, 100.0)
	preview_val = clamp(ghost_next, 0.0, 100.0)
	_val_lbl.text = "%.0f -> %.0f" % [current_val, preview_val]
	var t: SceneTreeTween = create_tween()
	t.tween_property(_fill, "rect_size:x", 240.0 * (current_val / 100.0), 0.25).set_trans(Tween.TRANS_QUART)
	t.parallel().tween_property(_preview, "rect_size:x", 240.0 * (preview_val / 100.0), 0.25).set_trans(Tween.TRANS_QUART)
