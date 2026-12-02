class_name NeonDistrictBuilder
extends Spatial

const TRACK_WIDTH: float = 18.0
const WALL_HEIGHT: float = 2.4

var racing_path: Path
var checkpoints: Array = []
var grid_transforms: Array = []

func _ready() -> void:
	_build_circuit()

func _build_circuit() -> void:
	racing_path = Path.new()
	racing_path.name = "RacingLine"
	var curve: Curve3D = Curve3D.new()
	# ~2.52 km closed loop with 2 high-speed sweepers, 1 hairpin, 1 tunnel, 1 shortcut, 2 ramps
	var pts: Array = [
		Vector3(0, 0, 0),
		Vector3(0, 0, -260),
		Vector3(120, 0, -480),     # Sweeper 1
		Vector3(360, 4, -540),     # Ramp 1 (Big Air)
		Vector3(560, 0, -400),
		Vector3(620, 0, -140),     # Tunnel section
		Vector3(520, 0, 140),      # Hairpin approach
		Vector3(410, 0, 210),      # Hairpin apex
		Vector3(280, 0, 110),      # Sweeper 2 + Barrel-Roll Ramp
		Vector3(110, 0, 220),
		Vector3(0, 0, 140),
		Vector3(0, 0, 0)
	]
	for p in pts:
		curve.add_point(p)
	racing_path.curve = curve
	add_child(racing_path)

	var road_mat: ShaderMaterial = ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/wet_asphalt_gles2.shader"):
		road_mat.shader = load("res://shaders/wet_asphalt_gles2.shader")

	var total_len: float = curve.get_baked_length()
	var step_m: float = 20.0
	var count: int = int(total_len / step_m)
	var bldg_colors: Array = [Color("#121A2E"), Color("#18223C"), Color("#0F172A"), Color("#1E1B3A")]
	var neon_colors: Array = [Color("#00E5FF"), Color("#FF2E88"), Color("#A259FF"), Color("#FFB800")]

	for i in range(count):
		var d0: float = i * step_m
		var d1: float = min(total_len, (i + 1) * step_m)
		var p0: Vector3 = curve.interpolate_baked(d0)
		var p1: Vector3 = curve.interpolate_baked(d1)
		var seg_dir: Vector3 = (p1 - p0).normalized()
		var seg_len: float = max(1.0, p0.distance_to(p1))
		var mid: Vector3 = (p0 + p1) * 0.5
		var basis: Basis = Utils.basis_looking_at(seg_dir)

		# Road deck + collision
		_add_box_static(mid - Vector3(0, 0.5, 0), basis, Vector3(TRACK_WIDTH, 1.0, seg_len + 0.5), road_mat)

		# Smooth side barriers
		var right: Vector3 = basis.x
		var wall_mat: SpatialMaterial = SpatialMaterial.new()
		wall_mat.albedo_color = Color("#1B263B")
		_add_box_static(mid + right * (TRACK_WIDTH * 0.5 + 0.5) + Vector3(0, WALL_HEIGHT * 0.5, 0), basis, Vector3(1.0, WALL_HEIGHT, seg_len + 0.5), wall_mat)
		_add_box_static(mid - right * (TRACK_WIDTH * 0.5 + 0.5) + Vector3(0, WALL_HEIGHT * 0.5, 0), basis, Vector3(1.0, WALL_HEIGHT, seg_len + 0.5), wall_mat)

		# Modular city skyline buildings (varied heights/colors to prevent repetition)
		if i % 2 == 0:
			for side in [-1.0, 1.0]:
				var h: float = 18.0 + float((i * 17 + int(side + 2) * 13) % 44)
				var b_pos: Vector3 = mid + right * side * (TRACK_WIDTH * 0.5 + 14.0) + Vector3(0, h * 0.5, 0)
				var b_mat: SpatialMaterial = SpatialMaterial.new()
				b_mat.albedo_color = bldg_colors[(i + int(side > 0)) % bldg_colors.size()]
				b_mat.emission_enabled = true
				b_mat.emission = neon_colors[i % neon_colors.size()]
				b_mat.emission_energy = 0.25
				_add_visual_box(b_pos, basis, Vector3(16.0, h, 16.0), b_mat)

		# Tunnel roof along segment 55%..68%
		if i > int(count * 0.55) and i < int(count * 0.68):
			var roof_mat: SpatialMaterial = SpatialMaterial.new()
			roof_mat.albedo_color = Color("#0D1321")
			_add_visual_box(mid + Vector3(0, 8.5, 0), basis, Vector3(TRACK_WIDTH + 2.0, 1.2, seg_len + 0.5), roof_mat)

		# Barrel-roll curved ramp at ~78% lap
		if i == int(count * 0.78):
			var ramp_mat: SpatialMaterial = SpatialMaterial.new()
			ramp_mat.albedo_color = Color("#FF2E88")
			ramp_mat.emission_enabled = true
			ramp_mat.emission = Color("#FF2E88")
			ramp_mat.emission_energy = 1.4
			var ramp_basis: Basis = basis.rotated(basis.x, deg2rad(18.0)).rotated(basis.z, deg2rad(22.0))
			_add_box_static(mid + Vector3(0, 0.8, 0), ramp_basis, Vector3(5.5, 0.5, 14.0), ramp_mat)

		# Checkpoints every ~12%
		if i % int(max(1, count / 8)) == 0:
			checkpoints.append({"index": checkpoints.size(), "position": mid, "forward": seg_dir, "distance": d0})

	# 8-slot starting grid
	for slot in range(8):
		var row: int = slot / 2
		var col: int = slot % 2
		var d: float = fmod(total_len - 18.0 - row * 9.0, total_len)
		var pos: Vector3 = curve.interpolate_baked(d)
		var ahead: Vector3 = curve.interpolate_baked(fmod(d + 4.0, total_len))
		var b: Basis = Utils.basis_looking_at((ahead - pos).normalized())
		var lateral: float = -3.4 if col == 0 else 3.4
		grid_transforms.append(Transform(b, pos + b.x * lateral + Vector3(0, 0.45, 0)))

func _add_box_static(pos: Vector3, basis: Basis, size: Vector3, mat: Material) -> void:
	var sb: StaticBody = StaticBody.new()
	sb.transform = Transform(basis, pos)
	var cs: CollisionShape = CollisionShape.new()
	var box: BoxShape = BoxShape.new()
	box.extents = size * 0.5
	cs.shape = box
	sb.add_child(cs)
	var mi: MeshInstance = MeshInstance.new()
	var cm: CubeMesh = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = mat
	sb.add_child(mi)
	add_child(sb)

func _add_visual_box(pos: Vector3, basis: Basis, size: Vector3, mat: Material) -> void:
	var mi: MeshInstance = MeshInstance.new()
	mi.transform = Transform(basis, pos)
	var cm: CubeMesh = CubeMesh.new()
	cm.size = size
	mi.mesh = cm
	mi.material_override = mat
	add_child(mi)
