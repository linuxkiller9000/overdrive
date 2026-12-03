class_name RemoteAvatarBody
extends StaticBody
# Physics proxy for a remote peer's avatar. Gives the local car something real to
# hit (the vehicle's existing StaticBody branch handles the bounce/glance) and
# routes weapon hits to the owning peer, where damage is resolved against that
# player's own shield and health.
var peer_id: int = 0
var sync: Node = null

func take_combat_hit(attacker, damage: float, powerup_id: String) -> void:
	if sync != null and damage > 0.0:
		sync.forward_hit(peer_id, damage, powerup_id)
