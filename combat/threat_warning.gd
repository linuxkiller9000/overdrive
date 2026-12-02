class_name ThreatWarning
extends Node

signal threat_state_changed(active, direction_label, distance_m)

var active: bool = false
var direction_label: String = "REAR"
var nearest_distance: float = 999.0

func evaluate(player: ArcadeVehicle, projectiles: Array) -> void:
	var found: bool = false
	nearest_distance = 999.0
	for proj in projectiles:
		if not is_instance_valid(proj):
			continue
		if proj.target_car == player or (proj.owner_car != player and proj.global_transform.origin.distance_to(player.global_transform.origin) < 42.0):
			var d: float = proj.global_transform.origin.distance_to(player.global_transform.origin)
			if d < nearest_distance:
				nearest_distance = d
				var local_p: Vector3 = player.global_transform.xform_inv(proj.global_transform.origin)
				direction_label = "REAR" if local_p.z > 0.0 else ("LEFT" if local_p.x < 0.0 else "RIGHT")
				found = true
	if found and not active:
		Audio.play_sfx("res://audio/sfx/threat_warn.wav")
	active = found
	emit_signal("threat_state_changed", active, direction_label, nearest_distance)
