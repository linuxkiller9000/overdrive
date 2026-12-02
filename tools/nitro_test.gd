extends SceneTree
func _init() -> void:
	var data: CarData = load("res://data/cars/vortex_rs.tres") as CarData
	var ok: bool = true
	var n: NitroSystem
	# 1 tap starts normal, tap outside window ignored
	n = NitroSystem.new(); n.configure(data); n.amount = 60.0
	ok = ok and _chk("start normal", n.on_nitro_pressed() == NitroSystem.State.NORMAL)
	n.step(0.2, data)
	ok = ok and _chk("early tap ignored", n.on_nitro_pressed() == NitroSystem.State.NORMAL)
	ok = ok and _chk("window closed early", not n.is_in_perfect_window())
	n.step(0.6, data)
	ok = ok and _chk("window open at 0.8s", n.is_in_perfect_window())
	var before: float = n.amount
	ok = ok and _chk("perfect", n.on_nitro_pressed() == NitroSystem.State.PERFECT)
	ok = ok and _chk("refund", n.amount > before + 10.0)
	var m: float = n.step(0.1, data)
	ok = ok and _chk("perfect mult", abs(m - data.nitro_perfect_mult) < 0.001)
	# late tap: window gone
	n = NitroSystem.new(); n.configure(data); n.amount = 60.0
	n.on_nitro_pressed(); n.step(1.6, data)
	ok = ok and _chk("window closed late", not n.is_in_perfect_window())
	ok = ok and _chk("late tap not perfect", n.on_nitro_pressed() == NitroSystem.State.NORMAL)
	# burns out
	for i in range(400): n.step(0.05, data)
	ok = ok and _chk("burn ends idle", n.state == NitroSystem.State.IDLE and n.amount == 0.0)
	ok = ok and _chk("cannot start empty", n.on_nitro_pressed() == NitroSystem.State.IDLE)
	# shockwave
	n = NitroSystem.new(); n.configure(data); n.amount = 100.0
	n.on_nitro_pressed(); n.step(0.1, data)
	ok = ok and _chk("shockwave on double tap", n.on_nitro_pressed() == NitroSystem.State.SHOCKWAVE and n.shock_pending)
	n.step(1.0, data)
	ok = ok and _chk("shockwave running", n.state == NitroSystem.State.SHOCKWAVE)
	n.step(1.3, data)
	ok = ok and _chk("shockwave ends", n.state == NitroSystem.State.IDLE)
	# double tap NOT at full bar is not shockwave
	n = NitroSystem.new(); n.configure(data); n.amount = 70.0
	n.on_nitro_pressed(); n.step(0.1, data)
	ok = ok and _chk("no shockwave below full", n.on_nitro_pressed() != NitroSystem.State.SHOCKWAVE)
	# gain clamps
	n = NitroSystem.new(); n.configure(data); n.amount = 95.0; n.add_nitro(40.0)
	ok = ok and _chk("clamped", n.amount == n.capacity)
	print("[nitro] RESULT ", "PASS" if ok else "FAIL")
	quit()
func _chk(name: String, c: bool) -> bool:
	if not c: print("[nitro] FAIL ", name)
	return c
