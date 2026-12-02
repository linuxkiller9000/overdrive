class_name OdButton
extends Button

func _ready() -> void:
	rect_pivot_offset = rect_size * 0.5
	connect("focus_entered", self, "_on_focus_entered")
	connect("focus_exited", self, "_on_focus_exited")
	connect("pressed", self, "_on_pressed")

func _on_focus_entered() -> void:
	Audio.play_ui_focus()
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_focus_exited() -> void:
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.0, 1.0), 0.12)

func _on_pressed() -> void:
	Audio.play_ui_click()
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(0.96, 0.96), 0.06)
	t.tween_property(self, "rect_scale", Vector2(1.05, 1.05), 0.10)
