class_name SnowyPassBuilder
extends NeonDistrictBuilder
export(int) var route_variant: int = 0
func _ready() -> void:
	var snow: CPUParticles = CPUParticles.new()
	snow.amount = Settings.get_particle_budget()
	snow.lifetime = 2.4
	snow.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(45.0, 2.0, 45.0)
	snow.direction = Vector3(0.15, -1.0, 0.0)
	snow.initial_velocity = 8.0
	snow.translation = Vector3(0.0, 22.0, 0.0)
	add_child(snow)
