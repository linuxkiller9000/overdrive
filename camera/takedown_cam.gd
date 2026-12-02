class_name TakedownCam
extends Node
# The takedown slow-mo and camera orbit now live in ChaseCamera (it owns the camera and Engine.time_scale).
# Kept so existing references still load.

func _on_takedown(_attacker, _victim) -> void:
	pass
