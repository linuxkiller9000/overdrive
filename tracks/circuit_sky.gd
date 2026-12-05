extends MeshInstance
# Gradient sky dome for the converted circuits (Braga, Dijon, Fuente Alamo, Spa, ...).
# Those scenes render a flat background_color; this reuses the procedural tracks'
# proven GLES2 sky shader (gradient + sun disc + clouds) as a camera-following dome.
# No class_name on purpose: a new class needs an editor import, so builders preload
# this script instead.

const SKY_SHADER: String = "res://tracks/procedural/sky.shader"

static func create(look: TrackLook, sun: DirectionalLight) -> MeshInstance:
	var sky: MeshInstance = load("res://tracks/circuit_sky.gd").new()
	sky.name = "CircuitSky"
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 560.0
	sph.height = 1120.0
	sph.radial_segments = 32
	sph.rings = 16
	sky.mesh = sph
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load(SKY_SHADER)
	m.set_shader_param("top_color", look.sky_top)
	m.set_shader_param("horizon_color", look.sky_horizon)
	m.set_shader_param("sun_color", look.sun_color)
	m.set_shader_param("disc_gain", look.sun_disc_gain)
	m.set_shader_param("disc_pow", look.sun_disc_pow)
	m.set_shader_param("halo_gain", look.sun_halo_gain)
	# below the horizon the dome shows the same haze the ground fogs into, so the seam
	# between fogged distance and sky is not a line
	m.set_shader_param("ground_color", look.fog_color)
	m.set_shader_param("cloud_horizon", look.cloud_horizon)
	if sun != null:
		m.set_shader_param("sun_dir", sun.transform.basis.z)
	sky.material_override = m
	sky.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	return sky

func _process(_dt: float) -> void:
	var cam: Camera = get_viewport().get_camera()
	if cam == null:
		return
	global_transform = Transform(Basis(), cam.global_transform.origin)
