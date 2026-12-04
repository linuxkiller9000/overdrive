class_name RaceHUD
extends CanvasLayer

onready var pos_label: Label = $Root/TopLeft/PositionLabel
onready var lap_label: Label = $Root/TopLeft/LapLabel
onready var time_label: Label = $Root/TopRight/TimeLabel
onready var speed_label: Label = $Root/BottomRight/SpeedLabel
onready var gear_label: Label = $Root/BottomRight/GearLabel
onready var nitro_bar: ProgressBar = $Root/BottomRight/NitroBar
onready var countdown_label: Label = $Root/Center/CountdownLabel
onready var wrong_way_label: Label = $Root/Center/WrongWayLabel
onready var stunt_popup: StuntPopup = $Root/Center/StuntPopup

var _drift_chain: DriftChain = null
var _drift_chain_label: Label = null

const MirrorScript = preload("res://ui/hud/rear_mirror.gd")
var _duel_l: Label = null
const S = preload("res://ui/components/ui_style.gd")
var _mirror: Control = null
var _compact: bool = false
# Single player only: the rear mirror is never built for a split-screen seat (he asked).
var show_mirror: bool = true
var _nitro_moved: bool = false
var _timer: Label = null
var _spd: Label = null
var _spd_unit: Label = null
var _sb_sel: StyleBoxFlat = null
var _sb_idle: StyleBox = null
var _fonts_ok: bool = false
# Settings > AUDIO DEBUG: one line under the lap readout so he can read the audio state
# off his own phone instead of guessing why it is silent.
var _dbg: Label = null

func _intro(c: Control, dx: float, dy: float, delay: float) -> void:
	# fade in and slide in from an offset. Containers keep their layout, so only the fade applies to them.
	c.modulate.a = 0.0
	var t: SceneTreeTween = create_tween()
	t.tween_interval(delay)
	t.tween_property(c, "modulate:a", 1.0, 0.45)
	if c.get_parent() == self and (dx != 0.0 or dy != 0.0):
		var to: Vector2 = c.rect_position
		t.parallel().tween_property(c, "rect_position", to, 0.55).from(to + Vector2(dx, dy)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _style_floating() -> void:
	_fonts_ok = VisualServer.get_video_adapter_name() != ""
	if not _fonts_ok:
		return
	S.float_label(pos_label, 46, S.CYAN)
	S.float_label(lap_label, 34, S.TEXT, false)
	S.float_label(gear_label, 26, S.MUTED, false)
	S.float_label(countdown_label, 150, S.ORANGE_HOT)
	S.float_label(wrong_way_label, 64, S.RED)
	S.float_label(stunt_popup, 48, S.CYAN)
	time_label.visible = false
	speed_label.visible = false
	_timer = Label.new()
	_timer.align = Label.ALIGN_CENTER
	S.float_label(_timer, 58, S.TEXT)
	_timer.set_anchors_and_margins_preset(Control.PRESET_CENTER_TOP)
	_timer.margin_left = -200.0
	_timer.margin_right = 200.0
	_timer.margin_top = 176.0
	_timer.margin_bottom = 236.0
	add_child(_timer)
	_spd = Label.new()
	_spd.text = "0"          # a readout with no number under it reads as broken before the start
	_spd.align = Label.ALIGN_CENTER
	S.float_label(_spd, 84, S.TEXT)
	_spd.set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	_spd.margin_left = -290.0
	_spd.margin_right = -40.0
	_spd.margin_top = 276.0
	_spd.margin_bottom = 366.0
	add_child(_spd)
	_spd_unit = Label.new()
	_spd_unit.text = "KM/H"
	_spd_unit.align = Label.ALIGN_CENTER
	S.float_label(_spd_unit, 26, S.ORANGE)
	_spd_unit.set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
	_spd_unit.margin_left = -290.0
	_spd_unit.margin_right = -40.0
	_spd_unit.margin_top = 362.0
	_spd_unit.margin_bottom = 396.0
	add_child(_spd_unit)
	if show_mirror:
		_mirror = MirrorScript.new()
		_mirror.set_anchors_and_margins_preset(Control.PRESET_CENTER_TOP)
		_mirror.margin_left = -280.0
		_mirror.margin_right = 280.0
		_mirror.margin_top = 14.0
		_mirror.margin_bottom = 132.0
		add_child(_mirror)
	_intro(pos_label, 0, 0, 0.1)
	_intro(lap_label, 0, 0, 0.2)
	if _mirror != null:
		_intro(_mirror, 0, -160, 0.0)
	_intro(_timer, 0, -60, 0.35)
	_intro(_spd, 120, 0, 0.3)
	_intro(_spd_unit, 120, 0, 0.4)

# Split-screen seats are half a screen wide: the rear mirror sits over the position readout
# and on a dark track renders black anyway, so a seat HUD drops it and keeps the numbers.
func set_compact(on: bool) -> void:
	_compact = on
	if _mirror != null:
		_mirror.visible = not on
	_apply_compact_layout()

# A seat view is half a window wide, so the fixed pixel offsets laid out for a full window
# put the minimap over the top edge and the nitro cluster on the powerup chips. Compact
# pulls the minimap down to size and gives the bottom strip one baseline with three slots
# (seat-local px at 1080p): chips left (185-490), nitro middle-right (520-760), gear far
# right (stays in Root/BottomRight). Speed and minimap keep the top right edge. Nothing
# shares a row.
func _apply_compact_layout() -> void:
	if not _compact:
		return
	if _minimap != null:
		_minimap.margin_left = -240.0
		_minimap.margin_right = -40.0
		_minimap.margin_top = 14.0
		_minimap.margin_bottom = 204.0
	# The visible nitro bar is _nitro_fx (nitro_bar stays hidden), and Root is a
	# MarginContainer that lays its children out itself, so the readout is lifted out of
	# Root/BottomRight and hung off the HUD directly, into the middle-right bottom slot.
	var br: Control = get_node_or_null("Root/BottomRight") as Control
	if br != null and not _nitro_moved:
		var nb: Control = br.get_node_or_null("NitroBar") as Control
		if nb != null:
			br.remove_child(nb)
			add_child(nb)
			_nitro_moved = true
	for c in [nitro_bar, _nitro_fx]:
		if c != null and c.get_parent() == self:
			c.set_anchors_and_margins_preset(Control.PRESET_BOTTOM_LEFT)
			c.margin_left = 520.0
			c.margin_right = 760.0
			c.margin_top = -98.0
			c.margin_bottom = -24.0
			c.rect_min_size = Vector2(240, 74)
	var box: Control = get_node_or_null("PowerUpBar") as Control
	if box != null:
		box.set_anchors_and_margins_preset(Control.PRESET_BOTTOM_LEFT)
		box.margin_left = 185.0
		box.margin_right = 490.0
		box.margin_top = -136.0
		box.margin_bottom = -24.0
	# Full-size chips are 150 px; three plus separators is 470, over the 305 px slot.
	for chip in _pu_panels:
		chip.rect_min_size = Vector2(95, 112)

func _ready() -> void:
	_style_floating()
	Events.connect("stunt", self, "_on_stunt")
	Events.connect("takedown", self, "_on_takedown")
	Events.connect("drift_chain_changed", self, "_on_drift_chain_changed")
	wrong_way_label.visible = false
	stunt_popup.modulate.a = 0.0
	if show_mirror:
		# Main HUD only: touch overlay (self-hides on non-touch devices) and pause menu.
		add_child(preload("res://ui/hud/touch_controls.gd").new())
		add_child(preload("res://ui/hud/pause_menu.gd").new())

	var tl: Node = get_node_or_null("Root/TopLeft")
	if tl != null and _dbg == null:
		_dbg = Label.new()
		_dbg.name = "AudioDebug"
		_dbg.visible = false
		_dbg.add_color_override("font_color", Color("#D4AF37"))
		tl.add_child(_dbg)

	if not has_node("DriftChain"):
		_drift_chain = DriftChain.new()
		_drift_chain.name = "DriftChain"
		add_child(_drift_chain)
	else:
		_drift_chain = get_node("DriftChain") as DriftChain

	var br: Node = get_node_or_null("Root/BottomRight")
	if br != null:
		if not br.has_node("DriftChainLabel"):
			_drift_chain_label = Label.new()
			_drift_chain_label.name = "DriftChainLabel"
			_drift_chain_label.align = Label.ALIGN_RIGHT
			_drift_chain_label.add_color_override("font_color", Color("#D4AF37"))
			_drift_chain_label.visible = false
			br.add_child(_drift_chain_label)
		else:
			_drift_chain_label = br.get_node("DriftChainLabel") as Label

const NitroBarScript = preload("res://ui/hud/nitro_bar.gd")
var _nitro_fx: Control = null
const MiniMapScript = preload("res://ui/hud/minimap.gd")
const ThreatScript = preload("res://ui/hud/threat_warning.gd")
var _minimap: Control = null
var _threat: Control = null
const ChipScript = preload("res://ui/hud/powerup_chip.gd")
const HullPipsScript = preload("res://ui/hud/hull_pips.gd")
var _hull_pips: Control = null
var _pu_panels: Array = []
var _pu_labels: Array = []
const PU_SHORT: Dictionary = {
	"homing_triple": "HOMING x3", "rapid_bolts": "RAPID BOLTS", "radial_shockwave": "SHOCKWAVE",
	"leader_strike": "LEADER STRIKE", "mine": "MINE", "shield": "SHIELD", "repair": "REPAIR", "boost": "BOOST"
}

func _build_powerup_bar() -> void:
	var root: Node = get_node_or_null("Root")
	if root == null:
		return
	var box: HBoxContainer = HBoxContainer.new()
	box.name = "PowerUpBar"
	box.set_anchors_and_margins_preset(Control.PRESET_CENTER_BOTTOM)
	box.margin_left = -270.0
	box.margin_right = 270.0
	box.margin_top = -136.0
	box.margin_bottom = -24.0
	box.alignment = BoxContainer.ALIGN_CENTER
	box.add_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_hull_pips = HullPipsScript.new()
	_hull_pips.set_anchors_and_margins_preset(Control.PRESET_CENTER_TOP)
	_hull_pips.margin_left = -150.0
	_hull_pips.margin_right = 150.0
	_hull_pips.margin_top = 136.0
	_hull_pips.margin_bottom = 166.0
	add_child(_hull_pips)
	_intro(_hull_pips, 0, -80, 0.2)
	_intro(box, 0, 80, 0.4)
	for i in range(PowerUpInventory.MAX_SLOTS):
		var chip: Control = ChipScript.new()
		box.add_child(chip)
		_pu_panels.append(chip)
	_apply_compact_layout()   # the bar is built on the first frame, after set_compact ran

func _update_powerups(car: ArcadeVehicle) -> void:
	if _pu_panels.empty():
		_build_powerup_bar()
	if car.inventory == null:
		return
	_hull_pips.set_hull(car.inventory.health, car.inventory.max_health)
	for i in range(_pu_panels.size()):
		var has: bool = i < car.inventory.slots.size()
		var sel: bool = has and i == car.inventory.active_index
		_pu_panels[i].set_state(str(car.inventory.slots[i]) if has else "", sel)

func set_countdown(sec: int) -> void:
	if sec > 0:
		countdown_label.visible = true
		countdown_label.text = str(sec)
	else:
		countdown_label.text = "GO!"
		var t: SceneTreeTween = create_tween()
		t.tween_interval(0.55)
		t.tween_property(countdown_label, "visible", false, 0.01)

func update_hud(car: ArcadeVehicle, pos: int, total: int, laps: int, time_s: float, wrong_way: bool) -> void:
	pos_label.text = "POS %d / %d" % [pos, total]
	lap_label.text = "LAP %d / %d" % [min(car.current_lap, laps), laps]
	var mins: int = int(time_s) / 60
	var secs: float = fmod(time_s, 60.0)
	time_label.text = "%02d:%05.2f" % [mins, secs]
	speed_label.text = "%03d KM/H" % int(round(car.speed_kmh))
	gear_label.text = "GEAR %d%s" % [car.simulated_gear, " | DRIFT" if car.drift.is_drifting else ""]
	nitro_bar.visible = false
	if _timer != null:
		_timer.text = "%02d'%02d\"%02d" % [mins, int(secs), int(fmod(secs, 1.0) * 100.0)]
		_spd.text = "%d" % int(round(car.speed_kmh))
		if _mirror != null:
			_mirror.car = car
	if _nitro_fx == null:
		_nitro_fx = NitroBarScript.new()
		nitro_bar.get_parent().add_child(_nitro_fx)
		nitro_bar.get_parent().move_child(_nitro_fx, nitro_bar.get_index() + 1)
		Events.connect("nitro_gain", self, "_on_nitro_gain")
		_apply_compact_layout()   # the fx bar is built on the first frame, after set_compact ran
	_nitro_fx.car = car
	wrong_way_label.visible = wrong_way
	_update_powerups(car)
	if _dbg != null:
		_dbg.visible = Settings.audio_debug
		if Settings.audio_debug:
			_dbg.text = _audio_debug_text(car)
	if _drift_chain != null:
		_drift_chain.step(get_physics_process_delta_time(), car)

func _audio_debug_text(car: ArcadeVehicle) -> String:
	var state: String = "no audio node"
	var audio: Node = car.get_node_or_null("VehicleAudio")
	if audio == null:
		for c in car.get_children():
			if c.has_method("audio_state"):
				audio = c
				break
	if audio != null and audio.has_method("audio_state"):
		state = str(audio.audio_state())
	var eng: int = AudioServer.get_bus_index("Engine")
	var mas: int = AudioServer.get_bus_index("Master")
	var eng_db: float = AudioServer.get_bus_volume_db(eng) if eng != -1 else -999.0
	var mas_db: float = AudioServer.get_bus_volume_db(mas) if mas != -1 else -999.0
	return "AUDIO %s  ENG %.1f dB  MAS %.1f dB  BUSES %d  DEVICE %s" % [
		state, eng_db, mas_db, AudioServer.bus_count,
		OS.get_name()]

func _on_drift_chain_changed(car, multiplier: float) -> void:
	if _drift_chain_label == null:
		return
	if car is ArcadeVehicle and car.is_player:
		if multiplier > 1.05:
			_drift_chain_label.visible = true
			_drift_chain_label.text = "DRIFT x%.1f" % multiplier
		else:
			_drift_chain_label.visible = false

# Held finish banner: the race manager shows it for the beat between the line
# and the results board, so it must not fade like a stunt popup.
func show_finish(pos: int) -> void:
	stunt_popup.show_popup("FINISH   ·   P%d" % pos, Color("#D4AF37") if pos <= 3 else Color("#F2F2F2"), true)

func _on_stunt(car, stunt_type: String, _val: int) -> void:
	if car is ArcadeVehicle and car.is_player:
		stunt_popup.show_popup(stunt_type + "!", Color("#1E5AC8"))

func _on_takedown(attacker, _victim) -> void:
	if attacker is ArcadeVehicle and attacker.is_player:
		stunt_popup.show_popup("TAKEDOWN! +NITRO", Color("#D42A1E"))

func _on_nitro_gain(car, amount: float, reason: String) -> void:
	# stunts and takedowns already have their own popup; show the others here
	if car is ArcadeVehicle and car.is_player and (reason == "NEAR MISS" or reason == "AIRTIME"):
		stunt_popup.show_popup("%s +%d" % [reason, int(round(amount))], Color("#D4AF37"))

func set_map_data(curve: Curve3D, racers: Array, player) -> void:
	if _minimap == null:
		_minimap = MiniMapScript.new()
		_minimap.set_anchors_and_margins_preset(Control.PRESET_TOP_RIGHT)
		_minimap.margin_left = -290.0
		_minimap.margin_right = -40.0
		_minimap.margin_top = 20.0
		_minimap.margin_bottom = 270.0
		add_child(_minimap)
		_intro(_minimap, 140, 0, 0.15)
		_apply_compact_layout()
		_threat = ThreatScript.new()
		add_child(_threat)
	_minimap.set_data(curve, racers, player)
	_threat.car = player


# Duel readout: who you are racing and how far apart you are, in metres.
# Positive gap means you are ahead.
func set_duel(name: String, gap_m: float) -> void:
	if _duel_l == null:
		_duel_l = Label.new()
		_duel_l.align = Label.ALIGN_CENTER
		S.float_label(_duel_l, 24, S.ORANGE)
		_duel_l.set_anchors_and_margins_preset(Control.PRESET_CENTER_TOP)
		_duel_l.margin_left = -300.0
		_duel_l.margin_right = 300.0
		_duel_l.margin_top = 238.0
		_duel_l.margin_bottom = 270.0
		add_child(_duel_l)
		_intro(_duel_l, 0, -60, 0.35)
	var d: int = int(round(abs(gap_m)))
	var sign_txt: String = "+" if gap_m >= 0.0 else "-"
	_duel_l.text = "DUEL  %s   %s%d m" % [name.to_upper(), sign_txt, d]
	_duel_l.add_color_override("font_color", S.GREEN if gap_m >= 0.0 else S.RED)
	_duel_l.visible = true

# Mode readout for Elimination / Knockdown / Infected / Time Attack / Gate Drift.
# Floats above the power-up chips: one line that matters, one line of context.
var _mode_l: Label = null
var _mode_sub: Label = null

func set_mode_readout(d: Dictionary) -> void:
	if not _fonts_ok:
		return
	if _mode_l == null:
		_mode_l = Label.new()
		_mode_l.align = Label.ALIGN_CENTER
		_mode_l.set_anchors_and_margins_preset(Control.PRESET_CENTER_BOTTOM)
		_mode_l.margin_left = -420.0
		_mode_l.margin_right = 420.0
		_mode_l.margin_top = -274.0
		_mode_l.margin_bottom = -214.0
		add_child(_mode_l)
		S.float_label(_mode_l, 42, S.TEXT)
		_intro(_mode_l, 0, 70, 0.45)
		_mode_sub = Label.new()
		_mode_sub.align = Label.ALIGN_CENTER
		_mode_sub.set_anchors_and_margins_preset(Control.PRESET_CENTER_BOTTOM)
		_mode_sub.margin_left = -420.0
		_mode_sub.margin_right = 420.0
		_mode_sub.margin_top = -212.0
		_mode_sub.margin_bottom = -178.0
		add_child(_mode_sub)
		S.float_label(_mode_sub, 22, S.MUTED, false)
		_intro(_mode_sub, 0, 70, 0.5)
	_mode_l.text = str(d.get("line", ""))
	_mode_l.add_color_override("font_color", d.get("accent", S.TEXT))
	_mode_sub.text = str(d.get("sub", ""))
	_mode_sub.add_color_override("font_color", S.RED if bool(d.get("warn", false)) else S.MUTED)
