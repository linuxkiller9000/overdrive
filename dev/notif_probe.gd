extends SceneTree

func _init() -> void:
	print("[n] WM_FOCUS_OUT=", NOTIFICATION_WM_FOCUS_OUT)
	print("[n] WM_FOCUS_IN=", NOTIFICATION_WM_FOCUS_IN)
	print("[n] PAUSE=", Node.NOTIFICATION_PAUSED if false else -1)
	quit()
