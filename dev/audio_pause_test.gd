extends Node

# Does the engine loop stop when the tree pauses? Audio is not tied to _process,
# so without the guard the car keeps roaring over the pause menu.
func _ready() -> void:
	var va = VehicleAudio.new()
	va.player_owned = true
	add_child(va)
	yield(get_tree(), "idle_frame")
	print("[apause] engine loop playing=", va._idle_p.playing, " stream_paused=", va._idle_p.stream_paused)
	get_tree().paused = true
	va._process(0.016)
	print("[apause] tree paused -> stream_paused=", va._idle_p.stream_paused, " (oneshot=", va._oneshots[0].stream_paused, ")")
	get_tree().paused = false
	va._process(0.016)
	print("[apause] tree resumed -> stream_paused=", va._idle_p.stream_paused)
	get_tree().quit()
