extends Reference
# Own-art customization. Every part here is a primitive we build ourselves and place on
# the car's own body box (CarData.body_box_size / body_box_y), so no art is borrowed from
# anywhere and any car in the roster can wear it.
#
# Kit stages: 0 stock, 1 splitter + skirts, 2 splitter + skirts + rear wing.
# Underglow: one unlit additive quad under the car in a palette colour.
# Wheels are never painted and are not swapped here: on our models the wheels are part of
# the body mesh, so a wheel change needs new wheel meshes, not a paint call.

const BLACK: Color = Color("#14161A")
const GOLD: Color = Color("#D4AF37")

const KIT_NAMES: Array = ["STOCK", "SPLITTER", "FULL KIT"]
const KIT_COSTS: Array = [0, 4500, 12000]

static func kit_name(level: int) -> String:
	return str(KIT_NAMES[clamp(level, 0, KIT_NAMES.size() - 1)])

static func kit_cost(level: int) -> int:
	return int(KIT_COSTS[clamp(level, 0, KIT_COSTS.size() - 1)])

# Applies kit and underglow to an instanced car model. Safe to call twice: any part we
# already added is removed first.
static func apply(model: Spatial, car, cfg: Dictionary) -> void:
	if model == null or car == null:
		return
	var old: Node = model.get_node_or_null("CustomParts")
	if old != null:
		old.queue_free()
		model.remove_child(old)
	var root: Spatial = Spatial.new()
	root.name = "CustomParts"
	model.add_child(root)
	var level: int = int(cfg.get("kit", 0))
	if level > 0:
		_build_kit(root, car, level)
	var glow: String = str(cfg.get("underglow_hex", ""))
	if glow != "" and glow != "none":
		_build_glow(root, car, Color(glow))

static func _box(root: Spatial, size: Vector3, pos: Vector3, col: Color) -> MeshInstance:
	var mi: MeshInstance = MeshInstance.new()
	var cm: CubeMesh = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.albedo_color = col
	mat.metallic = 0.35
	mat.roughness = 0.42
	mi.material_override = mat
	mi.translation = pos
	root.add_child(mi)
	return mi

static func _build_kit(root: Spatial, car, level: int) -> void:
	var size: Vector3 = car.body_box_size
	if size == Vector3.ZERO:
		size = Vector3(1.8, 0.7, 4.2)
	var half_w: float = size.x * 0.5
	var half_l: float = size.z * 0.5
	var bottom: float = float(car.body_box_y) - size.y * 0.5
	var top: float = float(car.body_box_y) + size.y * 0.5
	# front splitter (forward is -Z)
	_box(root, Vector3(size.x * 1.02, 0.055, half_l * 0.30), Vector3(0.0, bottom + 0.03, -half_l * 0.88), BLACK)
	# side skirts
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.07, 0.10, half_l * 0.62), Vector3(side * half_w * 0.98, bottom + 0.07, 0.05), BLACK)
	if level < 2:
		return
	# rear wing: two uprights, the blade, gold end plates
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.06, 0.20, 0.10), Vector3(side * half_w * 0.62, top + 0.10, half_l * 0.80), BLACK)
	_box(root, Vector3(size.x * 0.94, 0.05, 0.36), Vector3(0.0, top + 0.21, half_l * 0.84), BLACK)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.03, 0.13, 0.30), Vector3(side * size.x * 0.46, top + 0.20, half_l * 0.84), GOLD)

static func _build_glow(root: Spatial, car, col: Color) -> void:
	var size: Vector3 = car.body_box_size
	if size == Vector3.ZERO:
		size = Vector3(1.8, 0.7, 4.2)
	var mi: MeshInstance = MeshInstance.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(size.x * 1.05, size.z * 0.72)
	mi.mesh = pm
	var mat: SpatialMaterial = SpatialMaterial.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.30)
	mat.flags_unshaded = true
	mat.flags_transparent = true
	mi.material_override = mat
	mi.translation = Vector3(0.0, float(car.body_box_y) - size.y * 0.5 + 0.015, 0.0)
	root.add_child(mi)
