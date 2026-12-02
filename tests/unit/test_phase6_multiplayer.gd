extends "res://addons/gut/test.gd"

func test_rank_matchmaking() -> void:
	assert_true(Matchmaker.is_rank_compatible(2450, 2600))
	assert_false(Matchmaker.is_rank_compatible(1250, 3400))
	var best: Dictionary = Matchmaker.select_best_lobby(2500, [
		{"id": "a", "host_rank": 1250, "players": 2, "max_players": 8},
		{"id": "b", "host_rank": 2450, "players": 3, "max_players": 8}
	])
	assert_eq(best.get("id", ""), "b")

func test_anti_cheat_speed_and_teleport() -> void:
	var ac: ServerAntiCheat = ServerAntiCheat.new()
	var ok_res: Dictionary = ac.validate_state(2, Vector3.ZERO, Vector3(0, 0, -4.0), 280.0, 315.0, 0.05)
	assert_true(ok_res["valid"])
	var bad_spd: Dictionary = ac.validate_state(2, Vector3.ZERO, Vector3(0, 0, -4.0), 999.0, 315.0, 0.05)
	assert_false(bad_spd["valid"])
	assert_eq(bad_spd["reason"], "speed_exceeded")
	var bad_tp: Dictionary = ac.validate_state(2, Vector3.ZERO, Vector3(0, 0, -250.0), 250.0, 315.0, 0.05)
	assert_false(bad_tp["valid"])
	assert_eq(bad_tp["reason"], "position_teleport")

func test_interpolation_under_100ms_latency_and_2pct_loss() -> void:
	var sim: NetSimulator = NetSimulator.new(1337)
	sim.latency_ms = 100.0
	sim.packet_loss_rate = 0.02
	var pred: ClientPrediction = ClientPrediction.new()
	var sent: int = 0
	var delivered: int = 0
	for i in range(100):
		var t: float = float(i) * 0.05
		if sim.send_packet(t, {"t": t, "pos": Vector3(0, 0, -t * 60.0), "rot_y": 0.0, "vel": Vector3(0, 0, -60.0)}):
			sent += 1
		for pkt in sim.poll_packets(t):
			delivered += 1
			pred.push_snapshot(pkt["t"], pkt["pos"], pkt["rot_y"], pkt["vel"])
	assert_gt(delivered, 80)
	var sample: Dictionary = pred.sample_interpolated(4.5)
	assert_false(sample.empty())
