class_name CoastalSunsetBuilder
extends NeonDistrictBuilder

export(int) var route_variant: int = 0

func _ready() -> void:
	_build_ocean_plane()

func _build_ocean_plane() -> void:
	var ocean: MeshInstance = MeshInstance.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(2200.0, 2200.0)
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.albedo_color = Color("#12365E")
	mat.metallic = 0.45
	mat.roughness = 0.18
	mat.emission_enabled = true
	mat.emission = Color("#FF6B35")
	mat.emission_energy = 0.15
	pm.material = mat
	ocean.mesh = pm
	ocean.translation = Vector3(250.0, -3.5, -180.0)
	add_child(ocean)
