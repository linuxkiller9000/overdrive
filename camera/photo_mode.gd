class_name PhotoMode
extends Spatial

const FILTERS: Array = ["Neon", "Noir", "Sunset", "Cyber"]

var active: bool = false
var hud_hidden: bool = false
var filter_index: int = 0
var cam: Camera

func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	cam = Camera.new()
	cam.fov = 60.0
	add_child(cam)

func toggle(source_cam: Camera) -> void:
	active = not active
	get_tree().paused = active
	if active and source_cam != null:
		cam.global_transform = source_cam.global_transform
		cam.current = true
	elif source_cam != null:
		source_cam.current = true

func cycle_filter() -> String:
	filter_index = (filter_index + 1) % FILTERS.size()
	return str(FILTERS[filter_index])

func toggle_hud(hud_node: CanvasLayer) -> void:
	hud_hidden = not hud_hidden
	if hud_node != null:
		hud_node.visible = not hud_hidden

func _process(delta: float) -> void:
	if not active:
		return
	var move: Vector3 = Vector3.ZERO
	move.z = Input.get_action_strength("brake") - Input.get_action_strength("accelerate")
	move.x = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	cam.translate(move * delta * 14.0)
