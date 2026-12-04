extends Node
# headless: keys together, throws both ways, damage + visual
func _ready() -> void:
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	var world := Spatial.new(); add_child(world)
	var a = ps.instance(); a.is_player = true
	a.car_data = load("res://cars_branded/m3_e46/m3_e46.tres")
	world.add_child(a)
	var b = ps.instance(); b.is_player = false; b.car_data = load("res://cars_branded/aventador/aventador.tres")
	world.add_child(b)
	a.global_transform.origin = Vector3(0, 0, 0); b.global_transform.origin = Vector3(0, 0, -30)
	a.controls_enabled = true
	var ok := true
	a.inventory.max_health = 100.0; a.inventory.health = 100.0; b.inventory.max_health = 100.0; b.inventory.health = 100.0
	# 1. simultaneous keys through the real InputMap bindings
	for code in [KEY_W, KEY_D, KEY_SPACE]:
		var e := InputEventKey.new(); e.scancode = code; e.pressed = true
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	var acc = Input.is_action_pressed("accelerate"); var st = Input.is_action_pressed("steer_right"); var hb = Input.is_action_pressed("handbrake")
	print("[key] accelerate+steer_right+handbrake held together: ", acc, st, hb)
	ok = ok and acc and st and hb
	var fe := InputEventKey.new(); fe.scancode = KEY_E; fe.pressed = true
	Input.parse_input_event(fe); Input.flush_buffered_events()
	print("[key] fire also pressed while the others are held: ", Input.is_action_pressed("fire"), Input.is_action_pressed("accelerate"), Input.is_action_pressed("steer_right"))
	ok = ok and Input.is_action_pressed("fire") and Input.is_action_pressed("accelerate")
	# 2. throws
	for id in ["homing_triple", "rapid_bolts", "mine", "radial_shockwave", "leader_strike"]:
		for fwd in [true, false]:
			a.inventory.slots = [id]; a.inventory.active_index = 0
			var before: int = world.get_child_count()
			if id == "radial_shockwave":
				# a burst, not a projectile: hits every car within 14 m, none outside
				b.global_transform.origin = Vector3(0, 0, -8); b.inventory.health = 100.0
				var hp0: float = b.inventory.health
				a.fire_active_powerup(fwd)
				var spawned := false
				for c in world.get_children():
					if c is CombatProjectile: spawned = true
				var hit: bool = b.inventory.health < hp0
				print("[throw] radial_shockwave fwd=", fwd, " b at 8 m hp ", hp0, " -> ", b.inventory.health, " projectile=", spawned, " ", "OK" if (hit and not spawned) else "BAD")
				ok = ok and hit and not spawned
				b.global_transform.origin = Vector3(0, 0, -30); b.inventory.health = 100.0
				continue
			a.fire_active_powerup(fwd)
			var p = null
			for c in world.get_children():
				if c is CombatProjectile: p = c
			var dz: float = p.velocity.z if p != null else 0.0
			var good: bool = p != null and ((dz < 0.0) == fwd)
			print("[throw] ", id, " fwd=", fwd, " vz=", snapped(dz, 0.1), " target=", (p.target_car.name if p != null and p.target_car != null else "none"), " ", "OK" if good else "BAD")
			ok = ok and good
			for c in world.get_children():
				if c is CombatProjectile: c.free()
	for id in ["shield", "repair", "boost"]:
		for fwd in [true, false]:
			a.inventory.slots = [id]; a.inventory.active_index = 0; a.inventory.health = 50.0
			a.fire_active_powerup(fwd)
			var any := false
			for c in world.get_children():
				if c is CombatProjectile: any = true
			print("[throw] ", id, " fwd=", fwd, " projectile=", any, " shield=", a.inventory.shield_timer, " hp=", a.inventory.health)
			ok = ok and not any
			a.inventory.shield_timer = 0.0
	# 3. damage
	a.inventory.health = 100.0; a.inventory.shield_timer = 0.0
	b.take_combat_hit(a, 35.0, "rapid_bolts")
	print("[dmg] projectile hit: hp ", b.inventory.health, " overlay on ", b._body_meshes.size() > 0 and b._body_meshes[0].material_overlay != null)
	ok = ok and b.inventory.health == 65.0 and b._body_meshes[0].material_overlay != null
	b._grace = 0.0; b._prev_lv = Vector3.ZERO; b.linear_velocity = Vector3(0, 0, -20)
	b._collision_damage(0.016)   # sets prev
	b._crash_cd = 0.0
	b.linear_velocity = Vector3(0, 0, -2)
	b._collision_damage(0.016)   # 18 m/s drop in one tick
	print("[dmg] crash (20 to 2 m/s): hp ", b.inventory.health)
	ok = ok and b.inventory.health < 40.0
	b._prev_lv = Vector3(0, 0, -20); b.linear_velocity = Vector3(0, 0, -19.7)
	var hp: float = b.inventory.health; b._collision_damage(0.016)
	print("[dmg] normal braking 0.3 m/s per tick: hp unchanged ", hp == b.inventory.health)
	ok = ok and hp == b.inventory.health
	b.inventory.shield_timer = 5.0; hp = b.inventory.health; b.take_combat_hit(a, 35.0, "x")
	print("[dmg] shielded hit absorbed: ", hp == b.inventory.health)
	ok = ok and hp == b.inventory.health
	b.inventory.shield_timer = 0.0; b.inventory.health = 100.0; b.update_damage_visual()
	print("[dmg] repaired -> overlay cleared: ", b._body_meshes[0].material_overlay == null)
	ok = ok and b._body_meshes[0].material_overlay == null
	# floating hull bar was removed from the race on purpose (6a97e33), nothing to assert here
	# 4. per-car hull, destruction, respawn setting
	b.inventory.max_health = float(b.car_data.max_hull); b.inventory.health = b.inventory.max_health
	var jeep = ps.instance(); jeep.is_player = false; jeep.car_data = load("res://cars_branded/wrangler/wrangler.tres"); world.add_child(jeep)
	print("[hull] aventador max ", b.inventory.max_health, " (", int(round(b.inventory.max_health / 10.0)), " pips)  wrangler max ", jeep.inventory.max_health, " (", int(round(jeep.inventory.max_health / 10.0)), " pips)")
	ok = ok and jeep.inventory.max_health > b.inventory.max_health * 1.5
	b.global_transform = Transform(Basis().rotated(Vector3.UP, 1.0), Vector3(40, 0, 10))
	var spot: Vector3 = b.global_transform.origin
	b.take_combat_hit(a, 999.0, "x")
	print("[destroy] wrecked=", b.is_wrecked, " hp=", b.inventory.health)
	ok = ok and b.is_wrecked and b.inventory.health == 0.0
	var hp0: float = b.inventory.health
	b.take_combat_hit(a, 10.0, "x")
	a.inventory.slots = ["homing_triple"]; a.inventory.active_index = 0
	a.global_transform.origin = Vector3(40, 0, 30)
	a.fire_active_powerup(true)
	var tgt = null
	for c in world.get_children():
		if c is CombatProjectile:
			tgt = c.target_car
			c.free()
	print("[destroy] untargetable: ", tgt != b, "  no damage while down: ", b.inventory.health == hp0)
	ok = ok and tgt != b and b.inventory.health == hp0
	var t: float = 0.0
	var back_early: bool = false
	for i in range(4):
		b._physics_process(1.0); t += 1.0
		if not b.is_wrecked: back_early = true
	print("[destroy] still down after 4 s: ", not back_early)
	ok = ok and not back_early
	b._physics_process(1.2)
	var xf: Transform = b.global_transform
	var moved: float = xf.origin.distance_to(spot)
	print("[respawn on] back after 5.2 s: ", not b.is_wrecked, "  distance from destruction spot (m, includes 0.6 drop height): ", snapped(moved, 0.01), "  hp=", b.inventory.health, " shield=", b.inventory.shield_timer)
	ok = ok and not b.is_wrecked and moved < 0.8
	b.inventory.shield_timer = 0.0
	Settings.respawn_after_destroy = false
	b.take_combat_hit(a, 999.0, "x")
	for i in range(8): b._physics_process(1.0)
	print("[respawn off] stays down: ", b.is_wrecked and b.eliminated)
	ok = ok and b.is_wrecked and b.eliminated
	Settings.respawn_after_destroy = true
	print("[combat] RESULT ", "PASS" if ok else "FAIL")
	get_tree().quit()
