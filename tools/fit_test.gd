extends SceneTree
func _init() -> void:
	var ps: PackedScene = load("res://vehicle/Vehicle.tscn")
	for id in ["branded/m3_e46", "branded/wrangler", "branded/aventador", "generic/coupe_33"]:
		var kind: String = id.split("/")[0]
		var cid: String = id.split("/")[1]
		var d = load("res://cars_%s/%s/%s.tres" % [kind, cid, cid])
		var v = ps.instance()
		v.car_data = d
		root.add_child(v)
		var s: String = cid
		for w in v.wheels:
			s += " (%.2f,%.2f)" % [w.translation.x, w.translation.z]
		var cs: CollisionShape = v.get_node("CollisionShape")
		s += " box " + str(cs.shape.extents * 2.0) + " y=" + str(cs.translation.y)
		print("[fit] ", s)
	quit()
