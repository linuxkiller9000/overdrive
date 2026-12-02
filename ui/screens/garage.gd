extends Control

const CAR_LIST: Array = [
	"res://data/cars/stratos_gt.tres",
	"res://data/cars/cobalt_zx.tres",
	"res://data/cars/lynx_coupe.tres",
	"res://data/cars/mirage_v6.tres",
	"res://data/cars/vortex_rs.tres",
	"res://data/cars/talon_r.tres",
	"res://data/cars/zenith_gt3.tres"
]
const PAINT_SWATCHES: Array = ["#00E5FF", "#FF2E88", "#FFB800", "#3DDC84", "#A259FF", "#FFFFFF"]
const PAINT_TYPE_NAMES: Array = ["Metallic", "Matte", "Chrome", "Pearl"]
const DECAL_NAMES: Array = ["None", "Dual Stripe", "Cyber Chevron", "Apex Side"]
const LIGHT_PRESETS: Array = [
	{"name": "Neon Night", "color": Color("#44D9FF"), "energy": 1.35},
	{"name": "Studio Cool", "color": Color("#E0F0FF"), "energy": 1.65},
	{"name": "Sunset Warm", "color": Color("#FF944D"), "energy": 1.45}
]

onready var car_mesh: MeshInstance = $Stage/Viewport/GarageRoot/CarPivot/VortexMesh
onready var car_pivot: Spatial = $Stage/Viewport/GarageRoot/CarPivot
onready var cam: Camera = $Stage/Viewport/GarageRoot/Camera
onready var key_light: DirectionalLight = $Stage/Viewport/GarageRoot/KeyLight
onready var info_label: Label = $Overlay/VBox/CarInfo
onready var back_btn: Button = $Overlay/VBox/Actions/BackButton

var _car_idx: int = 4
var _paint_idx: int = 0
var _paint_type: int = 0
var _decal_idx: int = 0
var _light_idx: int = 0
var _paint_mat: ShaderMaterial

func _ready() -> void:
	_paint_mat = ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/car_paint_gles2.shader"):
		_paint_mat.shader = load("res://shaders/car_paint_gles2.shader")
	car_mesh.material_override = _paint_mat
	_load_selected_car()
	back_btn.grab_focus()

func _load_selected_car() -> void:
	var path: String = CAR_LIST[_car_idx]
	Game.selected_car_path = path
	var data: CarData = load(path) as CarData
	if data == null:
		return
	if ResourceLoader.exists(data.mesh_lod0_path):
		car_mesh.mesh = load(data.mesh_lod0_path)
	var cfg: Dictionary = Progression.get_car_customization(data.id)
	_paint_type = int(cfg["paint_type"])
	_decal_idx = int(cfg["decal_style"])
	_paint_mat.set_shader_param("base_color", Color(str(cfg["paint_hex"])))
	_paint_mat.set_shader_param("paint_type", _paint_type)
	_paint_mat.set_shader_param("decal_style", _decal_idx)
	var unlocked: bool = Progression.is_car_unlocked(data.id)
	var lock_txt: String = "UNLOCKED" if unlocked else ("LOCKED (%d/%d BP)" % [Progression.get_blueprints(data.id), data.blueprints_required])
	info_label.text = "%s (%s) | CLASS %s | RANK %d | %s | %s / %s" % [
		data.display_name, data.manufacturer, data.car_class, Progression.get_effective_rank(data),
		lock_txt, PAINT_TYPE_NAMES[_paint_type], DECAL_NAMES[_decal_idx]
	]

func _process(delta: float) -> void:
	var orbit: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	car_pivot.rotate_y((0.35 + orbit * 1.6) * delta)
	var zoom: float = Input.get_action_strength("brake") - Input.get_action_strength("accelerate")
	cam.translation.z = clamp(cam.translation.z + zoom * delta * 3.0, 3.6, 7.5)

func _on_CyclePaintButton_pressed() -> void:
	_paint_idx = (_paint_idx + 1) % PAINT_SWATCHES.size()
	_paint_type = (_paint_type + 1) % PAINT_TYPE_NAMES.size()
	_decal_idx = (_decal_idx + 1) % DECAL_NAMES.size()
	var data: CarData = load(CAR_LIST[_car_idx]) as CarData
	var cfg: Dictionary = Progression.get_car_customization(data.id)
	cfg["paint_hex"] = PAINT_SWATCHES[_paint_idx]
	cfg["paint_type"] = _paint_type
	cfg["decal_style"] = _decal_idx
	Progression.save_car_customization(data.id, cfg)
	_load_selected_car()

func _on_CycleLightButton_pressed() -> void:
	_light_idx = (_light_idx + 1) % LIGHT_PRESETS.size()
	var p: Dictionary = LIGHT_PRESETS[_light_idx]
	key_light.light_color = p["color"]
	key_light.light_energy = p["energy"]

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
