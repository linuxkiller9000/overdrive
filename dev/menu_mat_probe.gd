extends Node
const CarPainter = preload("res://vehicle/car_painter.gd")

var menu: Control = null

func _ready() -> void:
	menu = (load("res://ui/screens/MainMenu.tscn") as PackedScene).instance()
	add_child(menu)
	call_deferred("_after")

func _after() -> void:
	var tt: Node = menu.get_node_or_null("GarageBackdrop/Viewport/GarageStage/CarTurntable")
	print("[probe] turntable=", tt)
	if tt != null:
		var meshes: Array = []
		CarPainter.collect_meshes(tt, meshes)
		for m in meshes:
			var mi: MeshInstance = m
			var mo: Material = mi.material_override
			if mo is ShaderMaterial:
				var sm: ShaderMaterial = mo
				print("[probe] '%s' shader=%s base=%s src=%s lum=%s force=%s emis=%s met=%s rough=%s bright=%s wheels=%s/%s" % [
					mi.name, sm.shader.resource_path.get_file(),
					str(sm.get_shader_param("base_color")), str(sm.get_shader_param("src_color")),
					str(sm.get_shader_param("lum_mean")), str(sm.get_shader_param("force_paint")),
					str(sm.get_shader_param("emission_scale")), str(sm.get_shader_param("paint_metallic")),
					str(sm.get_shader_param("paint_roughness")), str(sm.get_shader_param("bright_key")),
					str(sm.get_shader_param("wheel0")), str(sm.get_shader_param("wheel1"))])
			else:
				print("[probe] '%s' override=%s" % [mi.name, str(mo)])
	var we: Node = menu.get_node_or_null("GarageBackdrop/Viewport/GarageStage/WorldEnvironment")
	if we != null:
		var env: Environment = we.environment
		print("[probe] env bg=%d ambient=%s energy=%s glow=%s" % [env.background_mode, str(env.ambient_light_color), str(env.ambient_light_energy), str(env.glow_enabled)])
		print("[probe] env ambient_src=%d sky=%s" % [env.ambient_light_source, str(env.background_sky) if env.background_sky != null else "none"])
	var lights: Array = []
	_collect_lights(menu.get_node("GarageBackdrop/Viewport/GarageStage"), lights)
	for l in lights:
		print("[probe] light %s color=%s energy=%.2f" % [l.name, str(l.light_color), l.light_energy])
	get_tree().quit()

func _collect_lights(n: Node, out: Array) -> void:
	if n is Light:
		out.append(n)
	for c in n.get_children():
		_collect_lights(c, out)
