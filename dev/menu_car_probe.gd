extends Node
const CarPainter = preload("res://vehicle/car_painter.gd")

func _ready() -> void:
	for path in ["res://cars_branded/aventador/aventador.glb", "res://cars_branded/aventador/aventador_hi.glb"]:
		var ps: PackedScene = load(path) as PackedScene
		if ps == null:
			print("[probe] missing ", path)
			continue
		var car: Spatial = ps.instance()
		add_child(car)
		var meshes: Array = []
		CarPainter.collect_meshes(car, meshes)
		print("[probe] ", path, " meshes=", meshes.size())
		for m in meshes:
			var mi: MeshInstance = m
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			var src = mi.mesh.surface_get_material(0)
			if not (src is SpatialMaterial):
				continue
			var sm: SpatialMaterial = src
			if sm.albedo_texture == null:
				print("[probe]   '%s' no texture albedo=%s" % [mi.name, str(sm.albedo_color)])
				continue
			var img: Image = sm.albedo_texture.get_data()
			if img == null:
				print("[probe]   '%s' texture unreadable" % mi.name)
				continue
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.lock()
			var n := 0
			var acc := Vector3(0, 0, 0)
			var lum := 0.0
			var hacc := 0.0
			var hs := 0.0
			var stepx: int = max(1, img.get_width() / 128)
			var stepy: int = max(1, img.get_height() / 128)
			var x := 0
			while x < img.get_width():
				var y := 0
				while y < img.get_height():
					var c: Color = img.get_pixel(x, y)
					var mx: float = max(c.r, max(c.g, c.b))
					var mn: float = min(c.r, min(c.g, c.b))
					var sat: float = (mx - mn) / max(mx, 0.02)
					if sat > 0.35 and mx > 0.15:
						acc += Vector3(c.r, c.g, c.b)
						lum += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
						hacc += c.s
						hs += 1.0
						n += 1
					y += stepy
				x += stepx
			img.unlock()
			if n > 0:
				var mean: Vector3 = acc / float(n)
				print("[probe]   '%s' %dx%d texels=%d mean=(%.3f, %.3f, %.3f) lum=%.3f sat=%.2f" % [
					mi.name, img.get_width(), img.get_height(), n, mean.x, mean.y, mean.z, lum / float(n), hacc / hs])
			else:
				print("[probe]   '%s' no saturated texels" % mi.name)
		car.queue_free()
	get_tree().quit()
