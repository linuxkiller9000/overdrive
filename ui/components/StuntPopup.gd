class_name StuntPopup
extends Label

func show_popup(label_text: String, accent: Color = Color("#1E5AC8"), hold: bool = false) -> void:
	text = label_text
	add_color_override("font_color", accent)
	modulate.a = 1.0
	rect_scale = Vector2(0.5, 0.5)
	var t: SceneTreeTween = create_tween()
	t.tween_property(self, "rect_scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rect_scale", Vector2(1.0, 1.0), 0.10)
	if hold:
		return
	t.tween_interval(0.95)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
