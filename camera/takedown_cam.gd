class_name TakedownCam
extends Node

var _active_timer: float = 0.0

func _ready() -> void:
	Events.connect("takedown", self, "_on_takedown")

func _on_takedown(attacker, _victim) -> void:
	if attacker is ArcadeVehicle and attacker.is_player:
		_active_timer = 0.65
		Engine.time_scale = 0.35

func _process(delta: float) -> void:
	if _active_timer > 0.0:
		_active_timer -= delta / max(0.05, Engine.time_scale)
		if _active_timer <= 0.0:
			Engine.time_scale = 1.0
