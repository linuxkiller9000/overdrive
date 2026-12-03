extends "res://addons/gut/test.gd"
# Power-up gameplay: triple bolts, radial shockwave AoE, boost, repair, and the
# rule that hits resolve on the victim (shield absorbs, no damage).

func _world() -> Node:
	var w: Node = Node.new()
	add_child_autofree(w)
	return w

func _car(world: Node, pos: Vector3) -> ArcadeVehicle:
	var v: ArcadeVehicle = (load("res://vehicle/Vehicle.tscn") as PackedScene).instance()
	v.car_data = load("res://cars_generic/fairheaven_sw/fairheaven_sw.tres")
	world.add_child(v)
	v.global_transform.origin = pos
	v.inventory.max_health = 100.0
	v.inventory.health = 100.0
	return v

func test_homing_triple_fires_three_bolts() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	a.inventory.slots = ["homing_triple"]
	a.inventory.active_index = 0
	a.fire_active_powerup(true)
	var n: int = 0
	for c in w.get_children():
		if c is CombatProjectile:
			n += 1
	assert_eq(n, 3, "homing_triple must throw three bolts")

func test_rapid_bolts_fires_one() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	a.inventory.slots = ["rapid_bolts"]
	a.inventory.active_index = 0
	a.fire_active_powerup(true)
	var n: int = 0
	for c in w.get_children():
		if c is CombatProjectile:
			n += 1
	assert_eq(n, 1)

func test_radial_shockwave_damages_nearby_not_self() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	var b: ArcadeVehicle = _car(w, Vector3(5.0, 0.0, 0.0))
	a.inventory.slots = ["radial_shockwave"]
	a.inventory.active_index = 0
	a.fire_active_powerup(true)
	assert_lt(b.inventory.health, 100.0, "car inside the radius takes damage")
	assert_eq(a.inventory.health, 100.0, "the shooter is never hit by its own blast")
	var far: ArcadeVehicle = _car(w, Vector3(40.0, 0.0, 0.0))
	assert_eq(far.inventory.health, 100.0, "car outside the radius is untouched")

func test_boost_fills_nitro() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	a.nitro.amount = 0.0
	a.inventory.slots = ["boost"]
	a.inventory.active_index = 0
	a.fire_active_powerup(true)
	assert_gt(a.nitro.amount, 20.0, "boost grants nitro")

func test_repair_heals() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	a.inventory.health = 30.0
	a.inventory.slots = ["repair"]
	a.inventory.active_index = 0
	a.fire_active_powerup(true)
	assert_eq(a.inventory.health, a.inventory.max_health)

func test_combat_hit_is_absorbed_by_shield() -> void:
	var w: Node = _world()
	var a: ArcadeVehicle = _car(w, Vector3.ZERO)
	var b: ArcadeVehicle = _car(w, Vector3(3.0, 0.0, 0.0))
	b.inventory.shield_timer = 5.0
	b.take_combat_hit(a, 35.0, "rapid_bolts")
	assert_eq(b.inventory.health, 100.0, "shielded victim takes no damage")
	assert_false(b.is_wrecked)
