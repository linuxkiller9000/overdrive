extends Node

var enhanced_active: bool = false

func _ready() -> void:
	enhanced_active = (OS.get_current_video_driver() == OS.VIDEO_DRIVER_GLES3)
	if enhanced_active:
		print("[EnhancedRenderer] Optional GLES3 Enhanced mode active.")
	else:
		print("[EnhancedRenderer] Baseline GLES2 (OpenGL 2.1) renderer active.")

func apply_to_environment(env: Environment) -> void:
	if env == null or not enhanced_active:
		return
	env.ssao_enabled = true
	env.ss_reflections_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
