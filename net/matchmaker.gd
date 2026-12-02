class_name Matchmaker
extends Reference

const RANK_TOLERANCE: int = 450
const LAN_DISCOVERY_PORT: int = 28961

static func is_rank_compatible(host_rank: int, client_rank: int, tolerance: int = RANK_TOLERANCE) -> bool:
	return abs(host_rank - client_rank) <= tolerance

static func select_best_lobby(player_rank: int, lobbies: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_diff: int = 999999
	for lb in lobbies:
		var r: int = int(lb.get("host_rank", 0))
		var diff: int = abs(player_rank - r)
		if diff <= RANK_TOLERANCE and diff < best_diff and int(lb.get("players", 0)) < int(lb.get("max_players", 8)):
			best_diff = diff
			best = lb
	return best
