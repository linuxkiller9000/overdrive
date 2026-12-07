extends Node
const Tuning = preload("res://vehicle/tuning.gd")
func _ready() -> void:
	var cd = load("res://cars_branded/aventador/aventador.tres")
	var cid: String = str(cd.id)
	var upg: Dictionary = Save.data.get("upgrades", {})
	upg[cid] = {"engine": 3, "turbo": 2, "gearbox": 2, "brakes": 3, "tires": 2, "suspension": 2}
	Save.data["upgrades"] = upg
	print("[tune] stock force=%.0f top=%.1f brake=%.0f nitro=%.0f grip=%.2f steer=%.1f stiff=%.0f damp=%.0f" % [
		cd.max_engine_force, cd.top_speed_kmh, cd.brake_force, cd.nitro_capacity,
		cd.drift_slip_factor, cd.max_steer_deg, cd.suspension_stiffness, cd.suspension_damping])
	var t = Tuning.apply(cd, cid)
	print("[tune] tuned force=%.0f top=%.1f brake=%.0f nitro=%.0f grip=%.2f steer=%.1f stiff=%.0f damp=%.0f" % [
		t.max_engine_force, t.top_speed_kmh, t.brake_force, t.nitro_capacity,
		t.drift_slip_factor, t.max_steer_deg, t.suspension_stiffness, t.suspension_damping])
	print("[tune] shared resource untouched: %s" % str(cd.max_engine_force == load("res://cars_branded/aventador/aventador.tres").max_engine_force))
	get_tree().quit()
