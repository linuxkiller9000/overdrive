extends SceneTree
func _init() -> void:
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	var v = ps.instance()
	v.is_player = true
	root.add_child(v)
	var inv = v.inventory
	print("[pu] pick x4: ", v.pickup_powerup("mine"), v.pickup_powerup("shield"), v.pickup_powerup("boost"), v.pickup_powerup("repair"), " slots ", inv.slots)
	inv.cycle_slot(); print("[pu] active after cycle: ", inv.get_active_id())
	inv.cycle_slot(); inv.cycle_slot(); print("[pu] wrap: ", inv.get_active_id())
	inv.cycle_slot()
	var ev := InputEventAction.new(); ev.action = "cycle_powerup"; ev.pressed = true
	v.controls_enabled = true
	v._unhandled_input(ev); print("[pu] via input cycle -> ", inv.get_active_id())
	var f := InputEventAction.new(); f.action = "fire"; f.pressed = true
	v._unhandled_input(f); print("[pu] after fire slots: ", inv.slots, " shield: ", inv.shield_timer)
	print("[pu] pickup after fire (room again): ", v.pickup_powerup("repair"), inv.slots)
	quit()
