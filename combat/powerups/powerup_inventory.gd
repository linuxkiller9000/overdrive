class_name PowerUpInventory
extends Node

const MAX_SLOTS: int = 3
const ALL_IDS: Array = [
	"homing_triple", "rapid_bolts", "radial_shockwave", "leader_strike",
	"mine", "shield", "repair", "boost"
]

var slots: Array = []
var active_index: int = 0
var shield_timer: float = 0.0
var health: float = 100.0
var max_health: float = 100.0

func add_powerup(powerup_id: String) -> bool:
	if slots.size() >= MAX_SLOTS:
		return false
	slots.append(powerup_id)
	return true

func cycle_slot() -> int:
	if slots.size() <= 1:
		active_index = 0
		return active_index
	active_index = (active_index + 1) % slots.size()
	return active_index

func get_active_id() -> String:
	if slots.empty():
		return ""
	active_index = int(clamp(active_index, 0, slots.size() - 1))
	return str(slots[active_index])

func consume_active() -> String:
	if slots.empty():
		return ""
	active_index = int(clamp(active_index, 0, slots.size() - 1))
	var id: String = str(slots[active_index])
	slots.remove(active_index)
	if active_index >= slots.size():
		active_index = max(0, slots.size() - 1)
	return id

func has_shield() -> bool:
	return shield_timer > 0.0

func apply_damage(amount: float) -> bool:
	if has_shield():
		return false
	health = max(0.0, health - amount)
	return health <= 0.0

func step(delta: float) -> void:
	if shield_timer > 0.0:
		shield_timer = max(0.0, shield_timer - delta)
