extends Node

signal race_started()
signal lap_completed(car, lap)
signal takedown(attacker, victim)
signal stunt(car, type, value)
signal nitro_state_changed(car, state)
signal position_changed(car, position)
signal powerup_fired(car, powerup_id, forward)
signal powerup_hit(attacker, victim, powerup_id)
signal drift_chain_changed(car, multiplier)
signal car_destroyed(car)
signal car_eliminated(car)
