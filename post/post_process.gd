class_name PostProcessStack
extends CanvasLayer

onready var rect: ColorRect = $PostRect
var mat: ShaderMaterial
var _bypass: bool = false

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://post/post.shader")
	if ResourceLoader.exists("res://post/lut/neon_night_lut.png"):
		mat.set_shader_param("lut_texture", load("res://post/lut/neon_night_lut.png"))
	rect.material = mat
	_refresh_look()
	call_deferred("_refresh_look")
	Settings.connect("settings_changed", self, "_apply_preset")
	_apply_preset()

func _refresh_look() -> void:
	if mat == null:
		return
	var nodes: Array = get_tree().get_nodes_in_group("track_look")
	if nodes.empty():
		return
	var lk = nodes[0].get("look")
	if lk == null:
		return
	if lk.lut_path != "" and ResourceLoader.exists(lk.lut_path):
		mat.set_shader_param("lut_texture", load(lk.lut_path))
	mat.set_shader_param("lut_strength", lk.lut_strength)
	mat.set_shader_param("exposure", lk.exposure)
	# Looks graded on raw renders (the converted circuits) opt out of the whole
	# stack: tonemap, vignette, grain. The rect is the only draw, so hiding it
	# hands the frame through untouched.
	_bypass = lk.get("post_grade") == false
	rect.visible = not _bypass

func _apply_preset() -> void:
	visible = true
	if mat == null:
		return
	var enable_blur: bool = Settings.motion_blur and Settings.quality_preset >= Settings.PRESET_MEDIUM
	mat.set_shader_param("radial_blur_strength", 0.025 if enable_blur else 0.0)

func update_speed_effects(speed_norm: float, nitro_active: bool) -> void:
	if mat == null:
		return
	var blur_val: float = (clamp(speed_norm - 0.55, 0.0, 1.0) * 0.05) if (Settings.motion_blur and Settings.quality_preset >= Settings.PRESET_MEDIUM) else 0.0
	mat.set_shader_param("radial_blur_strength", blur_val)
	mat.set_shader_param("nitro_distortion", 0.85 if nitro_active else 0.0)
