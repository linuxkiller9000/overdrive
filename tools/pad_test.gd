extends SceneTree
# headless check: godot --path . -s res://tools/pad_test.gd
func _init() -> void:
	var ok: bool = true
	var pb = root.get_node("PadBindings")
	var key_count_before: int = 0
	for a in pb.ACTIONS:
		for e in InputMap.get_action_list(a[0]):
			if e is InputEventKey:
				key_count_before += 1
	print("[pad] keyboard events before: ", key_count_before)
	print("[pad] default accelerate: ", pb.binding_text("accelerate"), " handbrake: ", pb.binding_text("handbrake"), " respawn: ", pb.binding_text("respawn"))
	# rebind handbrake to X, and steer_left to right-stick left
	var stolen: String = pb.bind("handbrake", {"t": "button", "index": 2})
	pb.bind("steer_left", {"t": "axis", "axis": 2, "dir": -1})
	print("[pad] stolen: '", stolen, "'  handbrake now: ", pb.binding_text("handbrake"), "  steer_left: ", pb.binding_text("steer_left"))
	var found: bool = false
	for e in InputMap.get_action_list("handbrake"):
		if e is InputEventJoypadButton and e.button_index == 2:
			found = true
	ok = ok and found
	# duplicate: bind nitro to X -> handbrake must lose it
	var s2: String = pb.bind("nitro", {"t": "button", "index": 2})
	print("[pad] duplicate steal -> ", s2, "; handbrake now: ", pb.binding_text("handbrake"))
	ok = ok and s2 == "handbrake"
	# persistence: wipe memory, reload from disk
	pb.current = pb.defaults.duplicate(true)
	pb._load()
	pb.apply_all()
	print("[pad] after reload nitro: ", pb.binding_text("nitro"), " steer_left: ", pb.binding_text("steer_left"))
	ok = ok and pb.binding_text("nitro") == "X" and pb.binding_text("steer_left") == "Right Stick Left"
	# keyboard untouched
	var key_count_after: int = 0
	for a in pb.ACTIONS:
		for e in InputMap.get_action_list(a[0]):
			if e is InputEventKey:
				key_count_after += 1
	print("[pad] keyboard events after: ", key_count_after)
	ok = ok and key_count_after == key_count_before
	pb.reset_defaults()
	print("[pad] after revert nitro: ", pb.binding_text("nitro"), " file exists: ", File.new().file_exists(pb.SAVE_PATH))
	ok = ok and not File.new().file_exists(pb.SAVE_PATH)
	print("[pad] RESULT ", "PASS" if ok else "FAIL")
	quit()
