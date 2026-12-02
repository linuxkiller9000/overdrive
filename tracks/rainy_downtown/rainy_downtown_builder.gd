class_name RainyDowntownBuilder
extends NeonDistrictBuilder

export(int) var route_variant: int = 0

func _ready() -> void:
	_build_rain_fx()

func _build_rain_fx() -> void:
	var rain: CPUParticles = CPUParticles.new()
	rain.name = "RainParticles"
	rain.amount = Settings.get_particle_budget() * 2
	rain.lifetime = 0.9
	rain.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(40.0, 1.0, 40.0)
	rain.direction = Vector3(0.0, -1.0, 0.15)
	rain.initial_velocity = 32.0
	rain.translation = Vector3(0.0, 26.0, 0.0)
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = Vector3(0.03, 0.9, 0.03)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.albedo_color = Color(0.62, 0.85, 1.0, 0.55)
	mat.flags_transparent = true
	mesh.material = mat
	rain.mesh = mesh
	add_child(rain)

	# Wet screen-drop overlay
	var cl: CanvasLayer = CanvasLayer.new()
	cl.layer = 15
	var rect: ColorRect = ColorRect.new()
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = load("res://shaders/rain_drops_gles2.shader")
	rect.material = sm
	cl.add_child(rect)
	add_child(cl)
