extends "res://addons/gut/test.gd"
# Takedown blast numbers, tested without loading a car scene (the mesh-heavy
# Vehicle.tscn in a unit test is what made the headless gate run unstable).

const VehicleScript = preload("res://vehicle/vehicle.gd")

func test_blast_push_falls_off_and_stops_at_the_radius() -> void:
	var car = VehicleScript.new()
	var near: Vector3 = car._blast_push_for(0.0, Vector3.RIGHT)
	var mid: Vector3 = car._blast_push_for(4.5, Vector3.RIGHT)
	var edge: Vector3 = car._blast_push_for(car.BLAST_RADIUS, Vector3.RIGHT)
	var out: Vector3 = car._blast_push_for(30.0, Vector3.RIGHT)
	assert_gt(near.length(), mid.length(), "the push is strongest at the wreck")
	assert_gt(mid.length(), 0.0, "a car halfway out is still shoved")
	assert_almost_eq(edge.length(), 0.0, 0.01, "the push ends at the radius")
	assert_almost_eq(out.length(), 0.0, 0.01, "a car outside the radius is untouched")
	car.free()

func test_blast_push_points_away_from_the_wreck() -> void:
	var car = VehicleScript.new()
	var right: Vector3 = car._blast_push_for(3.0, Vector3.RIGHT)
	var left: Vector3 = car._blast_push_for(3.0, Vector3.LEFT)
	assert_gt(right.x, 0.0)
	assert_lt(left.x, 0.0)
	car.free()

func test_shield_blocks_combat_damage() -> void:
	var inv = load("res://combat/powerups/powerup_inventory.gd").new()
	inv.shield_timer = 5.0
	var hull_before: float = inv.health
	inv.apply_damage(40.0)
	assert_almost_eq(inv.health, hull_before, 0.01, "a shield blocks damage")
	inv.shield_timer = 0.0
	inv.apply_damage(40.0)
	assert_lt(inv.health, hull_before, "without a shield the same hit lands")
	inv.free()
