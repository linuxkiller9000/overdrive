extends Node

# Stuck-pedal check: a thumb that never lifts (focus loss, pause menu) must not
# leave the throttle pinned into the next race. Runs as a scene so the autoloads
# (TouchInput, Settings) exist.
func _ready() -> void:
	var overlay = load("res://ui/hud/touch_controls.gd").new()
	add_child(overlay)
	yield(get_tree(), "idle_frame")
	print("[touch] overlay ready, in group=", overlay.is_in_group("touch_controls"))
	TouchInput.throttle_target = 1.0
	TouchInput.throttle = 1.0
	TouchInput.steer_target = 1.0
	TouchInput.steer = 1.0
	TouchInput.brake_target = 1.0
	TouchInput.handbrake = true
	print("[touch] pinned: throttle=", TouchInput.throttle, " target=", TouchInput.throttle_target)
	overlay.drop_all()
	print("[touch] after drop_all: throttle=", TouchInput.throttle, " target=", TouchInput.throttle_target,
		" steer=", TouchInput.steer, " brake=", TouchInput.brake_target, " handbrake=", TouchInput.handbrake)
	TouchInput.throttle_target = 1.0
	TouchInput.throttle = 1.0
	overlay.notification(NOTIFICATION_WM_FOCUS_OUT)
	print("[touch] after WM_FOCUS_OUT: throttle=", TouchInput.throttle, " target=", TouchInput.throttle_target)
	get_tree().quit()
