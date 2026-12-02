class_name CarData
extends Resource

export(String) var id: String = "vortex_rs"
export(String) var display_name: String = "Vortex RS"
export(String) var manufacturer: String = "Kestrel Motors"
export(String, "D", "C", "B", "A", "S") var car_class: String = "B"
export(int) var rank: int = 2450
export(int) var blueprints_required: int = 0
export(String) var mesh_lod0_path: String = "res://vehicle/meshes/vortex_rs_lod0.obj"
# Optional real model (glb, Y-up, front = -Z, ~4.5 m long, wheels bottom at y=0). Empty = old procedural body.
export(String) var model_path: String = ""
# Rich tier (2048 px textures, up to 200k tris). Used ONLY for the player car. Empty = use model_path.
export(String) var model_path_hi: String = ""
export(float) var model_y: float = 0.0
export(float) var model_scale: float = 1.0
# Hull points. Each 10 hp is one pip on the HUD. Tough cars (trucks, off-roaders) have more.
export(float) var max_hull: float = 100.0
# Per-car fit measured from the glb by tools/car_measure.py. wheel_x_* = half track, wheel_z_* = axle position (front is -Z).
# All zero = keep the Vehicle.tscn defaults.
export(float) var wheel_x_f: float = 0.0
export(float) var wheel_x_r: float = 0.0
export(float) var wheel_z_f: float = 0.0
export(float) var wheel_z_r: float = 0.0
export(Vector3) var body_box_size: Vector3 = Vector3.ZERO
export(float) var body_box_y: float = 0.0
export(Color) var default_paint: Color = Color("#00E5FF")

# Performance ratings (0..100 UI scale)
export(float) var stat_top_speed: float = 82.0
export(float) var stat_acceleration: float = 85.0
export(float) var stat_handling: float = 80.0
export(float) var stat_nitro: float = 78.0

# Arcade physics tuning
export(float) var mass_kg: float = 1280.0
export(float) var top_speed_kmh: float = 315.0
export(float) var max_engine_force: float = 18500.0
export(float) var brake_force: float = 24000.0
export(float) var suspension_rest_length: float = 0.52
export(float) var suspension_stiffness: float = 42000.0
export(float) var suspension_damping: float = 4600.0
export(float) var max_steer_deg: float = 28.0
export(float) var drift_slip_factor: float = 0.42
export(float) var nitro_capacity: float = 100.0
export(float) var nitro_normal_mult: float = 1.24
export(float) var nitro_perfect_mult: float = 1.38
export(float) var nitro_shockwave_mult: float = 1.56
export(Curve) var engine_force_curve: Curve
export(Curve) var lateral_grip_curve: Curve
