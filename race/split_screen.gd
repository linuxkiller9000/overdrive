class_name SplitScreenManager
extends Control

export(int, 2, 4) var player_count: int = 2
onready var grid: GridContainer = $Grid

static func compute_scaled_preset(base_preset: int, players: int) -> int:
	# Drop 1 quality step for 2 players, 2 steps for 3-4 players (clamped to PRESET_LOW)
	var drop: int = 0 if players <= 1 else (1 if players == 2 else 2)
	return int(max(Settings.PRESET_LOW, base_preset - drop))

func _ready() -> void:
	configure_viewports(player_count)

func configure_viewports(players: int) -> void:
	player_count = int(clamp(players, 2, 4))
	var effective_preset: int = compute_scaled_preset(Settings.quality_preset, player_count)
	Settings.quality_preset = effective_preset
	Settings.apply_settings()

	for c in grid.get_children():
		c.queue_free()
	grid.columns = 1 if player_count == 2 else 2

	var shared_world: World = null
	for i in range(player_count):
		var vc: ViewportContainer = ViewportContainer.new()
		vc.stretch = true
		vc.size_flags_horizontal = SIZE_EXPAND_FILL
		vc.size_flags_vertical = SIZE_EXPAND_FILL
		var vp: Viewport = Viewport.new()
		vp.name = "PlayerViewport%d" % (i + 1)
		vp.own_world = (i == 0)
		if i == 0:
			shared_world = vp.find_world()
		elif shared_world != null:
			vp.world = shared_world
		var cam: ChaseCamera = ChaseCamera.new()
		cam.current = true
		vp.add_child(cam)
		vc.add_child(vp)
		grid.add_child(vc)
