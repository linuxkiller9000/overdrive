class_name ArcadeWheel
extends RayCast

export(bool) var is_front: bool = false
export(bool) var is_driven: bool = true
export(NodePath) var mesh_path: NodePath

var previous_compression: float = 0.0
var is_grounded: bool = false
var current_compression: float = 0.0
var contact_point: Vector3 = Vector3.ZERO
var contact_normal: Vector3 = Vector3.UP
var _mesh: Spatial = null

func _ready() -> void:
	enabled = true
	if mesh_path != NodePath(""):
		_mesh = get_node_or_null(mesh_path) as Spatial

func compute_suspension(car: RigidBody, data: CarData, delta: float) -> Vector3:
	cast_to = Vector3(0.0, -(data.suspension_rest_length + 0.36), 0.0)
	force_raycast_update()
	if not is_colliding():
		is_grounded = false
		previous_compression = 0.0
		current_compression = 0.0
		_update_visual(data.suspension_rest_length, 0.0, 0.0)
		return Vector3.ZERO

	is_grounded = true
	contact_point = get_collision_point()
	contact_normal = get_collision_normal()
	var dist: float = global_transform.origin.distance_to(contact_point)
	var compression: float = clamp(1.0 - ((dist - 0.36) / max(0.1, data.suspension_rest_length)), 0.0, 1.0)
	var spring_force: float = compression * data.suspension_stiffness
	var damper_force: float = ((compression - previous_compression) / max(0.001, delta)) * data.suspension_damping
	# Clamp the damper so a single hard frame (landing, spawn drop) cannot launch the car.
	damper_force = clamp(damper_force, -data.suspension_stiffness * 0.35, data.suspension_stiffness * 0.35)
	previous_compression = compression
	current_compression = compression
	# Never push harder than 2.2x the car's weight per wheel.
	var max_force: float = car.mass * 9.8 * 2.2
	var total_force: float = clamp(spring_force + damper_force, 0.0, max_force)
	var up_dir: Vector3 = car.global_transform.basis.y
	return up_dir * total_force

func _update_visual(rest_len: float, steer_rad: float, spin_rad: float) -> void:
	if _mesh == null:
		return
	var offset_y: float = -(rest_len * (1.0 - current_compression * 0.65))
	_mesh.translation.y = offset_y
	if is_front:
		_mesh.rotation.y = steer_rad
	_mesh.rotate_x(spin_rad)

func update_wheel_visual(rest_len: float, steer_rad: float, spin_rad: float) -> void:
	_update_visual(rest_len, steer_rad, spin_rad)
