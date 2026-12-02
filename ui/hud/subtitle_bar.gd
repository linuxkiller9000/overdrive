class_name SubtitleBar
extends Label

var _timer: float = 0.0

func show_subtitle(speaker: String, line: String, duration: float = 3.0) -> void:
	if not Settings.subtitles_enabled:
		return
	text = "[%s] %s" % [speaker, line]
	visible = true
	_timer = duration

func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			visible = false
