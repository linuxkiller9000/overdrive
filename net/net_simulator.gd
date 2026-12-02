class_name NetSimulator
extends Reference

var latency_ms: float = 100.0
var packet_loss_rate: float = 0.02
var _queue: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(seed_val: int = 42) -> void:
	_rng.seed = seed_val

func send_packet(now_s: float, payload: Dictionary) -> bool:
	if _rng.randf() < packet_loss_rate:
		return false
	_queue.append({"deliver_at": now_s + (latency_ms / 1000.0), "payload": payload})
	return true

func poll_packets(now_s: float) -> Array:
	var ready: Array = []
	var pending: Array = []
	for item in _queue:
		if float(item["deliver_at"]) <= now_s:
			ready.append(item["payload"])
		else:
			pending.append(item)
	_queue = pending
	return ready
