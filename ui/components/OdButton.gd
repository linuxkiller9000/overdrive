class_name OdButton
extends Button
# Shared button feel. On a touchscreen a tap used to fire two sounds (focus, then
# click) and nothing until the finger lifted, which reads as a dead button. On
# touch we give one immediate press cue instead, with a short vibration, and skip
# the focus cue that only makes sense for a mouse or a pad.

var _touch: bool = false

func _ready() -> void:
	_touch = OS.has_touchscreen_ui_hint()
	rect_pivot_offset = rect_size * 0.5
	connect("focus_entered", self, "_on_focus_entered")
	connect("focus_exited", self, "_on_focus_exited")
	connect("pressed", self, "_on_pressed")
	if _touch:
		connect("button_down", self, "_on_touch_down")
		connect("button_up", self, "_on_touch_up")
		# A finger needs a bigger target than a mouse pointer.
		rect_min_size = Vector2(rect_min_size.x, max(rect_min_size.y, 56.0))

func _on_focus_entered() -> void:
	if _touch:
		return
	Audio.play_ui_focus()
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_focus_exited() -> void:
	if _touch:
		return
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.0, 1.0), 0.12)

func _on_touch_down() -> void:
	Audio.play_ui_click()
	Input.vibrate_handheld(12)
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(0.94, 0.94), 0.05)

func _on_touch_up() -> void:
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.0, 1.0), 0.08)

func _on_pressed() -> void:
	if _touch:
		# The press cue already played on touch-down; do not double it here.
		return
	Audio.play_ui_click()
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(0.96, 0.96), 0.06)
	t.tween_property(self, "rect_scale", Vector2(1.05, 1.05), 0.10)
