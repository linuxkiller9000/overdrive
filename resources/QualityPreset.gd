class_name QualityPreset
extends Resource

export(String) var preset_name: String = "Low"
export(Vector2) var target_resolution: Vector2 = Vector2(1280, 720)
export(int) var max_particles: int = 24
export(bool) var enable_post_process: bool = true
export(bool) var enable_radial_blur: bool = false
export(bool) var enable_planar_reflection: bool = false
export(bool) var enable_realtime_shadows: bool = false
export(float) var lod_bias: float = 1.4
