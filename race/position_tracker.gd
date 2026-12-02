class_name PositionTracker
extends Reference

# Inner sorter class: Godot 3 cannot reference its own class_name inside the file,
# and sort_custom() needs an object that owns the comparator.
class ProgressSorter:
	static func cmp(a, b) -> bool:
		return a.race_progress > b.race_progress

static func sort_racers(racers: Array) -> Array:
	var sorted: Array = racers.duplicate()
	sorted.sort_custom(ProgressSorter, "cmp")
	return sorted
