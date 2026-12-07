extends Node
# Dev rig (harness only, never committed): numbers, no render. Prints the player car's speed every
# 30 frames so a fast frame can be picked before paying for a 1080p render.
#   godot --path . dev/speed_scan.tscn -- --track=res://data/tracks/desert_canyon_a.tres --frames=3000
var _n: int = 0
var _track: String = "res://data/tracks/desert_canyon_a.tres"
var _frames: int = 3000
var _car: Node = null

# harness only: the race manager by its non-null player_car property. find_node("RaceManager") returns
# null in this rig and _find_speed below grabs an AI car, which is how a speed scan reports the wrong
# vehicle's speed with no error.
func _find_rm(n: Node) -> Node:
	if n.get("player_car") != null:
		return n
	for c in n.get_children():
		var r: Node = _find_rm(c)
		if r != null:
			return r
	return null

func _find_speed(n: Node) -> Node:
	if n.get("speed_kmh") != null:
		return n
	for c in n.get_children():
		var r: Node = _find_speed(c)
		if r != null:
			return r
	return null

func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--track="):
			_track = a.substr(8)
		if a.begins_with("--frames="):
			_frames = int(a.substr(9))
	Game.selected_track_path = _track
	Game.quick_laps = 2
	add_child((load("res://race/Race.tscn") as PackedScene).instance())

func _process(_d: float) -> void:
	_n += 1
	if _car == null:
		var rm: Node = _find_rm(get_tree().get_root())
		if rm != null:
			_car = rm.get("player_car")
		else:
			_car = _find_speed(get_tree().get_root())
	if _car != null and _n % 30 == 0:
		print("[speed] frame %d  %.1f km/h" % [_n, float(_car.get("speed_kmh"))])
	if _n >= _frames:
		print("[speed] done at frame %d" % _n)
		get_tree().quit()
