extends "res://addons/gut/test.gd"
# Takedown blast numbers: the wreck shoves nearby cars, does no damage, and a
# shielded ram is not a takedown.

const VehicleScene = preload("res://vehicle/Vehicle.tscn")

func _make_car(at: Vector3):
	var v = VehicleScene.instance()
	v.car_data = load("res://data/cars/vortex_rs.tres")
	add_child(v)
	v.global_transform = Transform(Basis(), at)
	return v

func test_blast_push_falls_off_and_stops_at_the_radius() -> void:
	var a = _make_car(Vector3(0, 0, 0))
	yield(get_tree(), "idle_frame")
	var near: Vector3 = a._blast_push_for(0.0, Vector3.RIGHT)
	var mid: Vector3 = a._blast_push_for(4.5, Vector3.RIGHT)
	var edge: Vector3 = a._blast_push_for(9.0, Vector3.RIGHT)
	var out: Vector3 = a._blast_push_for(30.0, Vector3.RIGHT)
	assert_gt(near.length(), mid.length(), "the push is strongest at the wreck")
	assert_gt(mid.length(), 0.0, "a car halfway out is still shoved")
	assert_almost_eq(edge.length(), 0.0, 0.01, "the push ends at the radius")
	assert_almost_eq(out.length(), 0.0, 0.01, "a car outside the radius is untouched")
	a.queue_free()

func test_blast_is_impulse_only() -> void:
	var a = _make_car(Vector3(0, 0, 0))
	var b = _make_car(Vector3(2, 0, 0))
	yield(get_tree(), "idle_frame")
	var hull_before: float = b.inventory.health
	b.apply_impulse(a._blast_push_for(2.0, Vector3.RIGHT), Vector3(0.0, 0.8, 0.0))
	assert_eq(b.is_wrecked, false, "the blast never wrecks a neighbour")
	assert_almost_eq(b.inventory.health, hull_before, 0.01, "the blast does no damage")
	a.queue_free()
	b.queue_free()

func test_shield_blocks_bolt_damage() -> void:
	var a = _make_car(Vector3(0, 0, 0))
	var b = _make_car(Vector3(2, 0, 0))
	yield(get_tree(), "idle_frame")
	b.inventory.shield_timer = 5.0
	var hull_before: float = b.inventory.health
	b.take_combat_hit(a, 40.0, "rapid_bolts")
	assert_almost_eq(b.inventory.health, hull_before, 0.01, "a shield blocks bolt damage")
	assert_eq(b.is_wrecked, false)
	a.queue_free()
	b.queue_free()
