extends "res://addons/gut/test.gd"

func test_three_slot_inventory_and_shield() -> void:
	var inv: PowerUpInventory = PowerUpInventory.new()
	assert_true(inv.add_powerup("homing_triple"))
	assert_true(inv.add_powerup("shield"))
	assert_true(inv.add_powerup("mine"))
	assert_false(inv.add_powerup("boost")) # Max 3 slots
	assert_eq(inv.cycle_slot(), 1)
	assert_eq(inv.get_active_id(), "shield")
	assert_eq(inv.consume_active(), "shield")
	inv.shield_timer = 3.0
	assert_false(inv.apply_damage(50.0)) # Shield blocks damage
	assert_eq(inv.health, 100.0)

func test_modes_and_fan_challenges() -> void:
	var rules: ModeRules = ModeRules.new()
	rules.configure("Gate Drift")
	assert_gt(rules.add_gate_drift_points(200.0, true), 0)
	assert_eq(rules.add_gate_drift_points(200.0, false), 0)

	var fc: FanChallenges = FanChallenges.new()
	fc.record_stunt()
	fc.record_stunt()
	fc.record_speed(295.0)
	assert_eq(fc.fans_earned, 750)

func test_offline_daily_weekly_rotation_is_deterministic() -> void:
	var d1: Dictionary = OfflineEvents.get_daily_event({"year": 2026, "month": 12, "day": 2})
	var d2: Dictionary = OfflineEvents.get_daily_event({"year": 2026, "month": 12, "day": 2})
	var d3: Dictionary = OfflineEvents.get_daily_event({"year": 2026, "month": 12, "day": 3})
	assert_eq(d1["id"], d2["id"])
	assert_ne(d1["id"], d3["id"])
