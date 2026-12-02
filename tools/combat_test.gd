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
			a.fire_active_powerup(fwd)
			var p = null
			for c in world.get_children():
				if c is CombatProjectile: p = c
			var dz: float = p.velocity.z if p != null else 0.0
			var good: bool = p != null and ((dz < 0.0) == fwd)
			print("[throw] ", id, " fwd=", fwd, " vz=", snapped(dz, 0.1), " target=", (p.target_car.name if p != null and p.target_car != null else "none"), " ", "OK" if good else "BAD")
			ok = ok and good
			if p != null: p.free()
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
	b.inventory.health = 70.0; b.update_damage_visual()
	var shown: bool = b._bar != null and b._bar.visible
	print("[bar] AI bar visible at 70 hp: ", shown, "  hidden for player: ", a._bar == null)
	b.inventory.health = 100.0; b.update_damage_visual()
	print("[bar] hidden at full hp: ", not b._bar.visible)
	ok = ok and shown and not b._bar.visible and a._bar == null
	print("[combat] RESULT ", "PASS" if ok else "FAIL")
	get_tree().quit()
