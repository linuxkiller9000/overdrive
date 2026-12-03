class_name SplitScreenManager
extends Control

# Split-screen layouts, per the agreed shape:
#   2 players: two full-width halves, stacked.
#   3 players: two across the bottom, one narrower panel top centre, so the player up
#              there never gets more screen than the two below.
#   4 players: the four quadrants.
# Every view shares one 3D World, so the track is built once no matter how many players.

export(int, 2, 4) var player_count: int = 2
# preview_mode fills each view with a flat panel and a label instead of a camera. It is
# for rendering and checking the layout without a race running.
export(bool) var preview_mode: bool = false
# The race scene's own World, so every view renders the same track and cars instead of
# each viewport building a world of its own with nothing in it.
var shared_world: World = null
onready var grid: Control = $Grid

const GAP := 4.0
const PREVIEW_COLORS := [Color("#F2A33A"), Color("#00E5FF"), Color("#4DFF7A"), Color("#FF3B2F")]

static func compute_scaled_preset(base_preset: int, players: int) -> int:
	# Drop 1 quality step for 2 players, 2 steps for 3-4 players (clamped to PRESET_LOW)
	var drop: int = 0 if players <= 1 else (1 if players == 2 else 2)
	return int(max(Settings.PRESET_LOW, base_preset - drop))

# Rect for player i of n, in normalised 0..1 screen space.
static func layout_rect(i: int, n: int) -> Rect2:
	var half: float = 0.5
	if n <= 1:
		return Rect2(0.0, 0.0, 1.0, 1.0)
	if n == 2:
		# two full-width halves, stacked (he asked top/bottom, not left/right)
		return Rect2(0.0, 0.0 if i == 0 else half, 1.0, half)
	if n == 3:
		if i < 2:
			return Rect2(0.0 if i == 0 else half, half, half, half)
		# top centre: narrower than the bottom two and centred, so its area (0.22 of the
		# screen) stays below each bottom player's 0.25
		return Rect2(0.28, 0.0, 0.44, half)
	# four quadrants
	return Rect2(0.0 if i % 2 == 0 else half, 0.0 if i < 2 else half, half, half)

func _ready() -> void:
	configure_viewports(player_count)

func configure_viewports(players: int) -> void:
	player_count = int(clamp(players, 2, 4))
	var effective_preset: int = compute_scaled_preset(Settings.quality_preset, player_count)
	Settings.quality_preset = effective_preset
	Settings.apply_settings()

	for c in grid.get_children():
		c.queue_free()

	var world_ref: World = shared_world
	for i in range(player_count):
		var r: Rect2 = layout_rect(i, player_count)
		var vc: ViewportContainer = ViewportContainer.new()
		vc.stretch = true
		vc.anchor_left = r.position.x
		vc.anchor_top = r.position.y
		vc.anchor_right = r.position.x + r.size.x
		vc.anchor_bottom = r.position.y + r.size.y
		vc.margin_left = GAP * 0.5
		vc.margin_top = GAP * 0.5
		vc.margin_right = -GAP * 0.5
		vc.margin_bottom = -GAP * 0.5
		var vp: Viewport = Viewport.new()
		vp.name = "PlayerViewport%d" % (i + 1)
		vp.own_world = (i == 0 and world_ref == null)
		vp.handle_input_locally = false
		if world_ref == null and i == 0:
			world_ref = vp.find_world()
		if world_ref != null:
			vp.world = world_ref
		if preview_mode:
			var panel: ColorRect = ColorRect.new()
			panel.color = PREVIEW_COLORS[i % PREVIEW_COLORS.size()]
			panel.anchor_right = 1.0
			panel.anchor_bottom = 1.0
			vp.add_child(panel)
			var lab: Label = Label.new()
			lab.anchor_right = 1.0
			lab.anchor_bottom = 1.0
			lab.align = Label.ALIGN_CENTER
			lab.valign = Label.VALIGN_CENTER
			lab.text = "P%d" % (i + 1)
			lab.add_color_override("font_color", Color(0.03, 0.04, 0.07))
			vp.add_child(lab)
		else:
			var cam: ChaseCamera = ChaseCamera.new()
			cam.current = true
			vp.add_child(cam)
		vc.add_child(vp)
		grid.add_child(vc)
