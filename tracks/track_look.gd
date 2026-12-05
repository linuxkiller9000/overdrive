class_name TrackLook
extends Reference

# Sky and environment
# false = the race bypasses the post stack for this look (see day())
var post_grade: bool = true
var sky_top: Color = Color(0.031, 0.047, 0.122, 1.0)
var sky_horizon: Color = Color(0.376, 0.165, 0.392, 1.0)
var sky_ground: Color = Color(0.020, 0.027, 0.063, 1.0)
# cloud layer fade-in height above the horizon; lower pulls clouds down into the chase view
var cloud_horizon: float = 0.22

var background_color: Color = Color(0.0627451, 0.0509804, 0.121569, 1.0)
var ambient_color: Color = Color(0.203922, 0.254902, 0.415686, 1.0)
var ambient_energy: float = 0.26

var fog_enabled: bool = true
var fog_color: Color = Color(0.101961, 0.0745098, 0.203922, 1.0)
var fog_begin: float = 110.0
var fog_end: float = 620.0

var glow_enabled: bool = true
var glow_intensity: float = 0.95
var glow_strength: float = 1.1
var glow_bloom: float = 0.3

var sun_color: Color = Color(0.65, 0.82, 1.0, 1.0)
var sun_energy: float = 0.75
# visible sun disc in the sky shader (defaults are the original look)
var sun_disc_gain: float = 1.5
var sun_disc_pow: float = 600.0
var sun_halo_gain: float = 0.18

# Materials
var asphalt_color: Color = Color(0.035, 0.04, 0.055, 1.0)
var puddle_tint: Color = Color(0.08, 0.16, 0.28, 1.0)
var wetness: float = 0.55
var spill_color: Color = Color(0.0, 0.898, 1.0, 1.0)

# Car paint recipe: the palette paint shader is tuned for raw daylight; night looks run a
# strong ambient + filmic grade that washes body colour out, so they push the self-lit term
# harder. emission_scale multiplies the shader self-lit strength, paint_metallic overrides it.
var paint_emission_scale: float = 1.0
var paint_metallic: float = 0.20
# Night grade washes saturation out of bright body panels, so night looks feed the paint
# shader a more saturated, darker colour than the palette entry; the grade lifts and
# washes it back toward the true palette gold. The palette itself never changes.
var paint_saturation: float = 1.0
var paint_value: float = 1.0
# Degrees: the night LUT pushes hue up (gold goes lemon), so night feeds a more orange input.
var paint_hue_shift: float = 0.0

# Post
var lut_path: String = "res://post/lut/neon_night_lut.png"
var lut_strength: float = 0.65
var exposure: float = 1.08

# Builder palette
var bldg_colors: Array = [Color("#121A2E"), Color("#18223C"), Color("#0F172A"), Color("#1E1B3A")]
var neon_colors: Array = [Color("#00E5FF"), Color("#FF2E88"), Color("#A259FF"), Color("#FFB800")]
var wall_color: Color = Color("#1B263B")
var window_frame_color: Color = Color("#0A0E1A")
var balcony_color: Color = Color("#0E1424")
var window_warm_color: Color = Color("#FFE8C8")
var tunnel_roof_color: Color = Color("#0D1321")
var ramp_color: Color = Color("#FF2E88")
var chevron_a: Color = Color("#FFB800")
var chevron_b: Color = Color("#101018")
var braking_marker_color: Color = Color("#FFFFFF")
var lane_dash_color: Color = Color("#CFC8B4")
var checker_light: Color = Color("#B9B4A6")
var checker_dark: Color = Color("#0B0C12")
var lamp_pole_color: Color = Color("#0E1220")
var lamp_head_color: Color = Color("#FFE9B8")
var gantry_color: Color = Color("#141A2A")

static func night() -> TrackLook:
	var t: TrackLook = load("res://tracks/track_look.gd").new()
	# Measured on the race path (gold, chase cam): emission_scale 1.0 -> S 0.30, 2.0 -> S 0.26.
	# The wash is the filmic grade desaturating the bright body, not a lack of self-light;
	# more emission goes paler. Best reached is S 0.30 at scale 1.0 - the grade is off-limits.
	t.paint_emission_scale = 1.0
	t.paint_saturation = 1.6
	t.paint_value = 0.75
	t.paint_hue_shift = -16.0
	t.sky_top = Color(0.031, 0.047, 0.122, 1.0)
	t.sky_horizon = Color(0.376, 0.165, 0.392, 1.0)
	t.sky_ground = Color(0.020, 0.027, 0.063, 1.0)

	t.background_color = Color(0.0627451, 0.0509804, 0.121569, 1.0)
	t.ambient_color = Color(0.203922, 0.254902, 0.415686, 1.0)
	t.ambient_energy = 0.26

	t.fog_enabled = true
	t.fog_color = Color(0.101961, 0.0745098, 0.203922, 1.0)
	t.fog_begin = 110.0
	t.fog_end = 620.0

	t.glow_enabled = true
	t.glow_intensity = 0.95
	t.glow_strength = 1.1
	t.glow_bloom = 0.3

	t.sun_color = Color(0.65, 0.82, 1.0, 1.0)
	t.sun_energy = 0.75

	t.asphalt_color = Color(0.035, 0.04, 0.055, 1.0)
	t.puddle_tint = Color(0.08, 0.16, 0.28, 1.0)
	t.wetness = 0.55
	t.spill_color = Color(0.0, 0.898, 1.0, 1.0)

	t.lut_path = "res://post/lut/neon_night_lut.png"
	t.lut_strength = 0.65
	t.exposure = 1.08

	t.bldg_colors = [Color("#121A2E"), Color("#18223C"), Color("#0F172A"), Color("#1E1B3A")]
	t.neon_colors = [Color("#00E5FF"), Color("#FF2E88"), Color("#A259FF"), Color("#FFB800")]
	t.wall_color = Color("#1B263B")
	t.window_frame_color = Color("#0A0E1A")
	t.balcony_color = Color("#0E1424")
	t.window_warm_color = Color("#FFE8C8")
	t.tunnel_roof_color = Color("#0D1321")
	t.ramp_color = Color("#FF2E88")
	t.chevron_a = Color("#FFB800")
	t.chevron_b = Color("#101018")
	t.braking_marker_color = Color("#FFFFFF")
	t.lane_dash_color = Color("#CFC8B4")
	t.checker_light = Color("#B9B4A6")
	t.checker_dark = Color("#0B0C12")
	t.lamp_pole_color = Color("#0E1220")
	t.lamp_head_color = Color("#FFE9B8")
	t.gantry_color = Color("#141A2A")
	return t

static func day() -> TrackLook:
	# UNVERIFIED, values are a first guess to be tuned by eye
	var t: TrackLook = load("res://tracks/track_look.gd").new()
	# The converted circuits were graded and approved on raw harness renders; the
	# race's filmic tonemap + vignette washes exactly the contrast those grades
	# were measured on, so day-look circuits skip the post stack in the race.
	t.post_grade = false
	t.sky_top = Color(0.18, 0.45, 0.85, 1.0)
	t.sky_horizon = Color(0.68, 0.83, 0.96, 1.0)
	t.sky_ground = Color(0.28, 0.30, 0.32, 1.0)

	t.background_color = Color(0.55, 0.74, 0.92, 1.0)
	t.ambient_color = Color(0.75, 0.82, 0.92, 1.0)
	t.ambient_energy = 0.72

	t.fog_enabled = true
	t.fog_color = Color(0.68, 0.82, 0.95, 1.0)
	t.fog_begin = 240.0
	t.fog_end = 1100.0

	t.glow_enabled = false
	t.glow_intensity = 0.25
	t.glow_strength = 0.6
	t.glow_bloom = 0.08

	t.sun_color = Color(1.0, 0.95, 0.85, 1.0)
	t.sun_energy = 1.45

	t.asphalt_color = Color(0.14, 0.145, 0.155, 1.0)
	t.puddle_tint = Color(0.20, 0.24, 0.28, 1.0)
	t.wetness = 0.0
	t.spill_color = Color(0.85, 0.90, 0.96, 1.0)

	t.lut_path = "res://post/lut/neon_night_lut.png"
	t.lut_strength = 0.0
	t.exposure = 1.0

	t.bldg_colors = [Color("#6A7482"), Color("#7B8490"), Color("#5B6572"), Color("#8A9099")]
	t.neon_colors = [Color("#2B7CA8"), Color("#B84A5E"), Color("#6C5B8E"), Color("#C48A2C")]
	t.wall_color = Color("#5A6270")
	t.window_frame_color = Color("#2A303A")
	t.balcony_color = Color("#464D58")
	t.window_warm_color = Color("#D8E4EE")
	t.tunnel_roof_color = Color("#262B34")
	t.ramp_color = Color("#D9534F")
	t.chevron_a = Color("#F0AD4E")
	t.chevron_b = Color("#1F232A")
	t.braking_marker_color = Color("#FFFFFF")
	t.lane_dash_color = Color("#E8E4D8")
	t.checker_light = Color("#E0DDD2")
	t.checker_dark = Color("#1A1C22")
	t.lamp_pole_color = Color("#3A404A")
	t.lamp_head_color = Color("#FFF4D6")
	t.gantry_color = Color("#434A54")
	return t

static func docks() -> TrackLook:
	# Industrial docks: sodium lamps and steel, no pink. Same city geometry, colder and dimmer.
	var t: TrackLook = night()
	t.sky_top = Color(0.020, 0.028, 0.055, 1.0)
	t.sky_horizon = Color(0.150, 0.180, 0.220, 1.0)
	t.background_color = Color(0.040, 0.048, 0.062, 1.0)
	t.ambient_color = Color(0.180, 0.200, 0.230, 1.0)
	t.ambient_energy = 0.30
	t.fog_color = Color(0.060, 0.070, 0.085, 1.0)
	t.glow_intensity = 0.55
	t.glow_strength = 0.9
	t.neon_colors = [Color("#00E5FF"), Color("#FFB800"), Color("#8A93A6"), Color("#F2A33A")]
	t.ramp_color = Color("#FFB800")
	t.wetness = 0.35
	t.spill_color = Color(1.0, 0.78, 0.42, 1.0)
	t.lut_strength = 0.35
	t.exposure = 0.98
	return t

static func rainy() -> TrackLook:
	# Rainy downtown: dark, soaked, low contrast. Fog closes in early.
	var t: TrackLook = night()
	t.sky_top = Color(0.025, 0.030, 0.040, 1.0)
	t.sky_horizon = Color(0.120, 0.140, 0.170, 1.0)
	t.background_color = Color(0.045, 0.050, 0.060, 1.0)
	t.ambient_color = Color(0.150, 0.170, 0.195, 1.0)
	t.ambient_energy = 0.26
	t.fog_color = Color(0.070, 0.080, 0.095, 1.0)
	t.fog_begin = 60.0
	t.fog_end = 420.0
	t.glow_intensity = 0.70
	t.wetness = 0.95
	t.puddle_tint = Color(0.06, 0.10, 0.16, 1.0)
	t.neon_colors = [Color("#00E5FF"), Color("#A259FF"), Color("#FF2E88"), Color("#F2F2F2")]
	t.lut_strength = 0.45
	t.exposure = 0.95
	return t

static func snowy() -> TrackLook:
	# Snowy pass: overcast daylight, cold and bright, almost no glow.
	var t: TrackLook = night()
	t.sky_top = Color(0.520, 0.600, 0.720, 1.0)
	t.sky_horizon = Color(0.780, 0.830, 0.880, 1.0)
	t.background_color = Color(0.700, 0.760, 0.820, 1.0)
	t.ambient_color = Color(0.680, 0.740, 0.820, 1.0)
	t.ambient_energy = 0.60
	t.fog_enabled = true
	t.fog_color = Color(0.760, 0.810, 0.870, 1.0)
	t.fog_begin = 90.0
	t.fog_end = 560.0
	t.glow_enabled = false
	t.glow_intensity = 0.15
	t.sun_color = Color(0.95, 0.97, 1.0, 1.0)
	t.sun_energy = 1.05
	t.asphalt_color = Color(0.230, 0.250, 0.280, 1.0)
	t.wetness = 0.25
	t.lane_dash_color = Color("#FFFFFF")
	t.neon_colors = [Color("#F2F2F2"), Color("#00E5FF"), Color("#F2A33A"), Color("#8A93A6")]
	t.lut_strength = 0.20
	t.exposure = 1.0
	t.cloud_horizon = 0.1
	return t

static func desert() -> TrackLook:
	# Desert canyon: hot late afternoon, dust haze, hard sun, almost no neon.
	var t: TrackLook = night()
	t.sky_top = Color(0.360, 0.520, 0.780, 1.0)
	t.sky_horizon = Color(0.880, 0.720, 0.520, 1.0)
	t.background_color = Color(0.760, 0.680, 0.560, 1.0)
	t.ambient_color = Color(0.720, 0.620, 0.500, 1.0)
	t.ambient_energy = 0.55
	t.fog_enabled = true
	t.fog_color = Color(0.820, 0.700, 0.540, 1.0)
	t.fog_begin = 120.0
	t.fog_end = 700.0
	t.glow_enabled = false
	t.glow_intensity = 0.2
	t.sun_color = Color(1.0, 0.90, 0.72, 1.0)
	t.sun_energy = 1.30
	t.asphalt_color = Color(0.280, 0.250, 0.220, 1.0)
	t.wetness = 0.0
	t.lane_dash_color = Color("#F2E6D0")
	t.neon_colors = [Color("#F2A33A"), Color("#F2F2F2"), Color("#C81E1E"), Color("#FFB800")]
	t.lut_strength = 0.25
	t.exposure = 1.02
	t.cloud_horizon = 0.1
	return t

static func coastal() -> TrackLook:
	# Coastal sunset: low sun on the water, warm haze, long shadows.
	var t: TrackLook = night()
	t.sky_top = Color(0.180, 0.260, 0.480, 1.0)
	t.sky_horizon = Color(0.950, 0.560, 0.320, 1.0)
	t.background_color = Color(0.520, 0.400, 0.360, 1.0)
	t.ambient_color = Color(0.560, 0.460, 0.440, 1.0)
	t.ambient_energy = 0.48
	t.fog_enabled = true
	t.fog_color = Color(0.680, 0.480, 0.380, 1.0)
	t.fog_begin = 90.0
	t.fog_end = 600.0
	t.glow_enabled = true
	t.glow_intensity = 0.35
	t.sun_color = Color(1.0, 0.72, 0.48, 1.0)
	t.sun_energy = 1.15
	t.asphalt_color = Color(0.150, 0.140, 0.150, 1.0)
	t.wetness = 0.20
	t.lane_dash_color = Color("#E8DCC8")
	t.neon_colors = [Color("#F2A33A"), Color("#FFB800"), Color("#00E5FF"), Color("#F2F2F2")]
	t.ramp_color = Color("#F2A33A")
	t.lut_strength = 0.30
	t.exposure = 1.05
	t.cloud_horizon = 0.1
	return t

static func coastal_real() -> TrackLook:
	# Golden hour on a Mediterranean coast road: low warm sun, hazy orange horizon, blue sea.
	var t: TrackLook = day()
	t.sky_top = Color(0.42, 0.48, 0.66, 1.0)
	t.sky_horizon = Color(0.90, 0.68, 0.52, 1.0)
	t.sky_ground = Color(0.90, 0.68, 0.52, 1.0)
	t.background_color = Color(0.90, 0.68, 0.52, 1.0)
	t.fog_color = Color(0.90, 0.68, 0.52, 1.0)
	t.fog_begin = 160.0
	t.fog_end = 1300.0
	t.ambient_color = Color(0.62, 0.60, 0.70, 1.0)
	t.ambient_energy = 0.75
	t.sun_color = Color(1.0, 0.76, 0.52, 1.0)
	t.sun_energy = 1.5
	t.sun_disc_gain = 0.55
	t.sun_disc_pow = 1800.0
	t.sun_halo_gain = 0.30
	return t

static func desert_real() -> TrackLook:
	# High sun over red rock desert: pale blue sky, dusty ochre haze.
	var t: TrackLook = day()
	t.sky_top = Color(0.42, 0.56, 0.78, 1.0)
	t.sky_horizon = Color(0.86, 0.78, 0.66, 1.0)
	t.sky_ground = Color(0.86, 0.78, 0.66, 1.0)
	t.background_color = Color(0.86, 0.78, 0.66, 1.0)
	t.fog_color = Color(0.86, 0.78, 0.66, 1.0)
	t.fog_begin = 220.0
	t.fog_end = 1500.0
	t.ambient_color = Color(0.78, 0.74, 0.70, 1.0)
	t.ambient_energy = 0.55
	t.sun_color = Color(1.0, 0.94, 0.82, 1.0)
	t.sun_energy = 1.05
	t.sun_disc_gain = 0.55
	t.sun_disc_pow = 1800.0
	t.sun_halo_gain = 0.30
	return t

static func snowy_real() -> TrackLook:
	# Overcast alpine pass: pale grey sky, cold soft light, snow haze.
	var t: TrackLook = day()
	t.sky_top = Color(0.58, 0.65, 0.76, 1.0)
	t.sky_horizon = Color(0.82, 0.86, 0.90, 1.0)
	t.sky_ground = Color(0.82, 0.86, 0.90, 1.0)
	t.background_color = Color(0.82, 0.86, 0.90, 1.0)
	t.fog_color = Color(0.82, 0.86, 0.90, 1.0)
	t.fog_begin = 90.0
	t.fog_end = 950.0
	t.ambient_color = Color(0.80, 0.84, 0.92, 1.0)
	t.ambient_energy = 0.80
	t.sun_color = Color(0.96, 0.97, 1.0, 1.0)
	t.sun_energy = 0.95
	t.sun_disc_gain = 0.30
	t.sun_disc_pow = 3000.0
	t.sun_halo_gain = 0.34
	return t

static func spa() -> TrackLook:
	# Spa-Francorchamps: overcast Ardennes day. Pale grey-green sky, soft cool sun,
	# mist in the valleys (fog ends at 480 m, which the chunk distance cull relies on).
	var t: TrackLook = day()
	t.sky_top = Color(0.55, 0.60, 0.62, 1.0)
	t.sky_horizon = Color(0.78, 0.80, 0.76, 1.0)
	t.sky_ground = Color(0.35, 0.38, 0.34, 1.0)
	t.background_color = Color(0.66, 0.70, 0.70, 1.0)
	# neutral ambient: the old green-leaning value tinted every white and grey surface
	# (barriers, kerbs, run-off) a pale mint at distance, which read as a neon band
	t.ambient_color = Color(0.61, 0.63, 0.65, 1.0)
	t.ambient_energy = 0.62
	t.fog_enabled = true
	# cold blue-grey mist, no green bias: overcast Ardennes keeps its colour
	t.fog_color = Color(0.726, 0.751, 0.76, 1.0)
	t.fog_begin = 50.0
	t.fog_end = 400.0
	t.glow_enabled = false
	t.sun_color = Color(0.98, 0.97, 0.92, 1.0)
	t.sun_energy = 0.85
	t.wetness = 0.0
	t.lut_strength = 0.0
	t.exposure = 1.0
	return t

static func braga() -> TrackLook:
	# Circuito Vasco Sameiro, Braga: clear Atlantic daylight, Portugal. Bright blue
	# sky with a warm high sun, light haze at the horizon, no rain.
	var t: TrackLook = day()
	t.sky_top = Color(0.30, 0.55, 0.85, 1.0)
	t.sky_horizon = Color(0.72, 0.82, 0.92, 1.0)
	t.sky_ground = Color(0.38, 0.40, 0.36, 1.0)
	t.background_color = Color(0.58, 0.72, 0.86, 1.0)
	# 0.5+ ambient lights every face equally, so nothing has a dark side; a real sunlit
	# scene is nearer 0.2-0.3 ambient against a strong key
	t.ambient_color = Color(0.60, 0.63, 0.68, 1.0)
	t.ambient_energy = 0.20
	t.fog_enabled = true
	# haze pushed out so the near field keeps contrast; end stays at 520 because the
	# 480 m chunk cull relies on full fog cover by then
	t.fog_color = Color(0.675, 0.766, 0.866, 1.0)
	t.fog_begin = 200.0
	t.fog_end = 520.0
	t.glow_enabled = false
	t.sun_color = Color(1.0, 0.96, 0.88, 1.0)
	t.sun_energy = 1.6
	t.wetness = 0.0
	t.lut_strength = 0.0
	t.exposure = 1.0
	return t

static func dijon() -> TrackLook:
	# Dijon-Prenois, Burgundy: warm late-afternoon sun with dust haze in the air.
	# Low golden light, hazy warm horizon, long shadows across the Parabolique.
	var t: TrackLook = day()
	t.sky_top = Color(0.30, 0.52, 0.80, 1.0)
	t.sky_horizon = Color(0.80, 0.80, 0.77, 1.0)
	t.sky_ground = Color(0.42, 0.38, 0.30, 1.0)
	t.background_color = Color(0.62, 0.70, 0.80, 1.0)
	# warm gold stays, but the old 0.64 warm ambient plus dust fog from 70 m made the
	# whole frame monochrome tan; harder sun, less ambient, haze pushed out
	t.ambient_color = Color(0.60, 0.57, 0.52, 1.0)
	t.ambient_energy = 0.22
	t.fog_enabled = true
	# end stays at 480: the 440 m chunk cull relies on full cover by then
	t.fog_color = Color(0.72, 0.73, 0.70, 1.0)
	t.fog_begin = 180.0
	t.fog_end = 480.0
	t.glow_enabled = false
	t.sun_color = Color(1.0, 0.90, 0.74, 1.0)
	t.sun_energy = 1.55
	t.wetness = 0.0
	t.lut_strength = 0.0
	t.exposure = 1.0
	return t

static func fuente_alamo() -> TrackLook:
	# Fuente Alamo, Murcia: hard dry midday sun, bleached ground, dusty haze.
	# No shade, no crowd, the place has been shut for years.
	var t: TrackLook = day()
	t.sky_top = Color(0.42, 0.62, 0.88, 1.0)
	t.sky_horizon = Color(0.86, 0.86, 0.80, 1.0)
	t.sky_ground = Color(0.55, 0.50, 0.40, 1.0)
	t.background_color = Color(0.72, 0.78, 0.84, 1.0)
	# bleached is the brief, but 0.72 warm ambient plus dust fog from 120 m blew the
	# whole frame out; harder sun, less ambient, haze pushed out keeps it dry, not milk
	t.ambient_color = Color(0.66, 0.62, 0.54, 1.0)
	t.ambient_energy = 0.22
	t.fog_enabled = true
	# end stays at 600: the 560 m chunk cull relies on full cover by then
	t.fog_color = Color(0.824, 0.806, 0.733, 1.0)
	t.fog_begin = 220.0
	t.fog_end = 600.0
	t.glow_enabled = false
	t.sun_color = Color(1.0, 0.96, 0.88, 1.0)
	t.sun_energy = 1.6
	t.wetness = 0.0
	t.lut_strength = 0.0
	t.exposure = 1.0
	return t

static func jarama() -> TrackLook:
	# Jarama, Madrid: generic dry-day Spanish light. Same approved ratio as the
	# other converted circuits: low ambient against a strong sun so faces get a
	# dark side; day()'s sky, fog and sun colours kept. Sun 1.75: day()'s base
	# exposure sat near blowout, this keeps the ground mean within ~15 of it.
	var t: TrackLook = day()
	t.ambient_energy = 0.24
	t.sun_energy = 1.28
	t.exposure = 0.94
	# Madrid haze: warm and light, matched to the horizon so the ground does not end in a
	# darker band against the sky
	t.fog_color = Color(0.74, 0.83, 0.93, 1.0)
	t.fog_begin = 180.0
	t.fog_end = 760.0
	return t

static func cheste() -> TrackLook:
	# Circuit Ricardo Tormo, Cheste: bright Mediterranean daylight, warm and hazy.
	# Blue sky washed pale at the horizon, strong high sun, heat shimmer over the asphalt.
	var t: TrackLook = day()
	t.sky_top = Color(0.36, 0.58, 0.86, 1.0)
	t.sky_horizon = Color(0.84, 0.88, 0.90, 1.0)
	t.sky_ground = Color(0.52, 0.50, 0.42, 1.0)
	t.background_color = Color(0.66, 0.78, 0.90, 1.0)
	t.ambient_color = Color(0.70, 0.70, 0.66, 1.0)
	t.ambient_energy = 0.22
	t.fog_enabled = true
	t.fog_color = Color(0.822, 0.862, 0.882, 1.0)
	t.fog_begin = 130.0
	t.fog_end = 620.0
	t.glow_enabled = false
	t.sun_color = Color(1.0, 0.97, 0.90, 1.0)
	t.sun_energy = 1.55
	t.wetness = 0.0
	t.lut_strength = 0.0
	t.exposure = 1.0
	return t

static func rainy_real() -> TrackLook:
	# Wet downtown, daytime under heavy cloud: flat grey sky, cool diffuse light,
	# rain haze hanging between the towers, weak sun so wet asphalt keeps only a soft sheen.
	var t: TrackLook = day()
	t.sky_top = Color(0.30, 0.34, 0.40, 1.0)
	t.sky_horizon = Color(0.56, 0.59, 0.63, 1.0)
	t.sky_ground = Color(0.56, 0.59, 0.63, 1.0)
	t.background_color = Color(0.56, 0.59, 0.63, 1.0)
	t.fog_color = Color(0.53, 0.56, 0.61, 1.0)
	t.fog_begin = 70.0
	t.fog_end = 680.0
	t.ambient_color = Color(0.62, 0.66, 0.73, 1.0)
	t.ambient_energy = 0.75
	t.sun_color = Color(0.90, 0.92, 0.96, 1.0)
	t.sun_energy = 0.55
	return t

static func docks_real() -> TrackLook:
	# Container port on a damp, hazy morning: warm grey sky, soft light, wet concrete.
	var t: TrackLook = day()
	t.sky_top = Color(0.36, 0.42, 0.50, 1.0)
	t.sky_horizon = Color(0.68, 0.69, 0.68, 1.0)
	t.sky_ground = Color(0.68, 0.69, 0.68, 1.0)
	t.background_color = Color(0.68, 0.69, 0.68, 1.0)
	t.fog_color = Color(0.64, 0.66, 0.67, 1.0)
	t.fog_begin = 90.0
	t.fog_end = 900.0
	t.ambient_color = Color(0.66, 0.67, 0.70, 1.0)
	t.ambient_energy = 0.72
	t.sun_color = Color(0.96, 0.90, 0.80, 1.0)
	t.sun_energy = 0.75
	return t

static func by_name(n: String) -> TrackLook:
	var k: String = n.to_lower()
	if k == "day":
		return day()
	if k == "docks":
		return docks()
	if k == "rainy":
		return rainy()
	if k == "snowy":
		return snowy()
	if k == "desert":
		return desert()
	if k == "coastal":
		return coastal()
	if k == "desert_real":
		return desert_real()
	if k == "snowy_real":
		return snowy_real()
	if k == "coastal_real":
		return coastal_real()
	if k == "rainy_real":
		return rainy_real()
	if k == "docks_real":
		return docks_real()
	if k == "spa":
		return spa()
	if k == "braga":
		return braga()
	if k == "dijon":
		return dijon()
	if k == "fuente_alamo":
		return fuente_alamo()
	if k == "jarama":
		return jarama()
	if k == "cheste":
		return cheste()
	return night()
