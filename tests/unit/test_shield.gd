extends "res://addons/gut/test.gd"
# Shield gameplay: timed protection against damage, wrecks, takedowns and wall
# crash response, with absorb not consuming the timer.

func _make_car() -> ArcadeVehicle:
	var v: ArcadeVehicle = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	v.car_data = load("res://cars_generic/fairheaven_sw/fairheaven_sw.tres")
	add_child_autofree(v)
	return v

func test_inventory_step_decays_and_expires() -> void:
	var inv: PowerUpInventory = PowerUpInventory.new()
	inv.shield_timer = 0.5
	inv.step(0.2)
	assert_true(inv.has_shield())
	assert_almost_eq(inv.shield_timer, 0.3, 0.001)
	inv.step(0.3)
	assert_false(inv.has_shield())
	assert_eq(inv.shield_timer, 0.0)

func test_absorb_does_not_consume_timer() -> void:
	var v: ArcadeVehicle = _make_car()
	v.inventory.shield_timer = 5.0
	v.hurt(30.0)
	assert_eq(v.inventory.health, v.inventory.max_health)   # no damage
	assert_true(v.inventory.has_shield())                    # still shielded
	assert_almost_eq(v.inventory.shield_timer, 5.0, 0.001)   # timer intact
	assert_false(v.is_wrecked)

func test_unshielded_hurt_still_damages_and_wrecks() -> void:
	var v: ArcadeVehicle = _make_car()
	v.hurt(30.0)
	assert_eq(v.inventory.health, v.inventory.max_health - 30.0)
	v.hurt(999.0)
	assert_true(v.is_wrecked)

func test_wreck_attempt_blocked_by_shield() -> void:
	var v: ArcadeVehicle = _make_car()
	v.inventory.shield_timer = 5.0
	v.trigger_wreck(v)          # self path (elimination) must still wreck
	assert_true(v.is_wrecked)
	var v2: ArcadeVehicle = _make_car()
	v2.inventory.shield_timer = 5.0
	var other: ArcadeVehicle = _make_car()
	v2.trigger_wreck(other)     # attack from another car: absorbed
	assert_false(v2.is_wrecked)
	assert_eq(v2.inventory.health, v2.inventory.max_health)
	assert_true(v2.inventory.has_shield())

func test_combat_hit_blocked_by_shield() -> void:
	var v: ArcadeVehicle = _make_car()
	v.inventory.shield_timer = 5.0
	v.take_combat_hit(null, 40.0, "rapid_bolts")
	assert_eq(v.inventory.health, v.inventory.max_health)
	assert_false(v.is_wrecked)
