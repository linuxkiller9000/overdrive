extends Node
# Renders all 8 power-up icons plus the slot chips, and the 8 pickup meshes in 3D. Usage: -- --out=/tmp/x.png [--world]
const Icons = preload("res://ui/hud/powerup_icons.gd")
const Chip = preload("res://ui/hud/powerup_chip.gd")
var _n: int = 0
var _out: String = "/tmp/icons.png"
var _world: bool = false
func _ready() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--out="): _out = a.substr(6)
		if a == "--world": _world = true
	var bg: ColorRect = ColorRect.new(); bg.color = Color(0.1, 0.12, 0.16); bg.set_anchors_and_margins_preset(Control.PRESET_WIDE); if not _world: add_child(bg)
	if _world:
		var cam: Camera = Camera.new(); cam.translation = Vector3(0, 4, 12); cam.rotation_degrees = Vector3(-18, 0, 0); add_child(cam); cam.current = true
		var lt: DirectionalLight = DirectionalLight.new(); lt.rotation_degrees = Vector3(-50, 30, 0); add_child(lt)
		var fl: MeshInstance = MeshInstance.new(); var pm: PlaneMesh = PlaneMesh.new(); pm.size = Vector2(80, 80); fl.mesh = pm; add_child(fl)
		for i in range(8):
			var pu: PowerUpPickup = PowerUpPickup.new(); pu.powerup_id = Icons.IDS[i]; pu.translation = Vector3(-10.5 + i * 3.0, 0, 0); add_child(pu)
		return
	for i in range(8):
		var ch: Control = Chip.new()
		ch.rect_position = Vector2(40 + (i % 4) * 230, 40 + (i / 4) * 170)
		add_child(ch)
		ch.set_state(Icons.IDS[i], i == 1)
		ch.rect_size = Vector2(190, 140)
		ch.rect_min_size = Vector2(190, 140)
func _process(_d: float) -> void:
	_n += 1
	if _n == 40:
		var img: Image = get_viewport().get_texture().get_data(); img.flip_y(); img.save_png(_out); get_tree().quit()
