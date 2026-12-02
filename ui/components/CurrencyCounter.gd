class_name CurrencyCounter
extends Label

var displayed_value: int = 0

func animate_to(target_value: int, prefix: String = "", duration: float = 0.8) -> void:
	var t: SceneTreeTween = create_tween()
	t.tween_method(self, "_set_val", float(displayed_value), float(target_value), duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	displayed_value = target_value
	set_meta("prefix", prefix)

func _set_val(v: float) -> void:
	var pfx: String = str(get_meta("prefix")) if has_meta("prefix") else ""
	text = "%s%d" % [pfx, int(round(v))]
