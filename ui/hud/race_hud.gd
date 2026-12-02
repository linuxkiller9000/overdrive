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

func _ready() -> void:
	Events.connect("stunt", self, "_on_stunt")
	Events.connect("takedown", self, "_on_takedown")
	Events.connect("drift_chain_changed", self, "_on_drift_chain_changed")
	wrong_way_label.visible = false
	stunt_popup.modulate.a = 0.0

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
			_drift_chain_label.add_color_override("font_color", Color("#FFB800"))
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
	box.margin_top = -90.0
	box.margin_bottom = -24.0
	box.alignment = BoxContainer.ALIGN_CENTER
	box.add_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_hull_pips = HullPipsScript.new()
	_hull_pips.set_anchors_and_margins_preset(Control.PRESET_CENTER_TOP)
	_hull_pips.margin_left = -150.0
	_hull_pips.margin_right = 150.0
	_hull_pips.margin_top = 20.0
	_hull_pips.margin_bottom = 50.0
	add_child(_hull_pips)
	for i in range(PowerUpInventory.MAX_SLOTS):
		var pc: PanelContainer = PanelContainer.new()
		pc.rect_min_size = Vector2(170, 54)
		var l: Label = Label.new()
		l.align = Label.ALIGN_CENTER
		l.valign = Label.VALIGN_CENTER
		pc.add_child(l)
		box.add_child(pc)
		_pu_panels.append(pc)
		_pu_labels.append(l)

func _update_powerups(car: ArcadeVehicle) -> void:
	if _pu_panels.empty():
		_build_powerup_bar()
	if car.inventory == null:
		return
	_hull_pips.set_hull(car.inventory.health, car.inventory.max_health)
	for i in range(_pu_panels.size()):
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		var has: bool = i < car.inventory.slots.size()
		var sel: bool = has and i == car.inventory.active_index
		sb.bg_color = Color(0.10, 0.08, 0.04, 0.85) if sel else Color(0.05, 0.06, 0.09, 0.6)
		sb.border_color = Color("#F2A33A") if sel else Color(0.3, 0.33, 0.4, 0.8)
		_pu_panels[i].add_stylebox_override("panel", sb)
		var l: Label = _pu_labels[i]
		if has:
			var id: String = str(car.inventory.slots[i])
			l.text = str(PU_SHORT.get(id, id.to_upper()))
			l.add_color_override("font_color", Color("#FFD27A") if sel else Color(0.75, 0.78, 0.85))
		else:
			l.text = "EMPTY"
			l.add_color_override("font_color", Color(0.4, 0.43, 0.5))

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
	if _nitro_fx == null:
		_nitro_fx = NitroBarScript.new()
		nitro_bar.get_parent().add_child(_nitro_fx)
		nitro_bar.get_parent().move_child(_nitro_fx, nitro_bar.get_index() + 1)
		Events.connect("nitro_gain", self, "_on_nitro_gain")
	_nitro_fx.car = car
	wrong_way_label.visible = wrong_way
	_update_powerups(car)
	if _drift_chain != null:
		_drift_chain.step(get_physics_process_delta_time(), car)

func _on_drift_chain_changed(car, multiplier: float) -> void:
	if _drift_chain_label == null:
		return
	if car is ArcadeVehicle and car.is_player:
		if multiplier > 1.05:
			_drift_chain_label.visible = true
			_drift_chain_label.text = "DRIFT x%.1f" % multiplier
		else:
			_drift_chain_label.visible = false

func _on_stunt(car, stunt_type: String, _val: int) -> void:
	if car is ArcadeVehicle and car.is_player:
		stunt_popup.show_popup(stunt_type + "!", Color("#00E5FF"))

func _on_takedown(attacker, _victim) -> void:
	if attacker is ArcadeVehicle and attacker.is_player:
		stunt_popup.show_popup("TAKEDOWN! +NITRO", Color("#FF2E88"))

func _on_nitro_gain(car, amount: float, reason: String) -> void:
	# stunts and takedowns already have their own popup; show the others here
	if car is ArcadeVehicle and car.is_player and (reason == "NEAR MISS" or reason == "AIRTIME"):
		stunt_popup.show_popup("%s +%d" % [reason, int(round(amount))], Color("#4DFF7A"))

func set_map_data(curve: Curve3D, racers: Array, player) -> void:
	if _minimap == null:
		_minimap = MiniMapScript.new()
		_minimap.set_anchors_and_margins_preset(Control.PRESET_BOTTOM_LEFT)
		_minimap.margin_left = 40.0
		_minimap.margin_top = -320.0
		_minimap.margin_right = 320.0
		_minimap.margin_bottom = -40.0
		add_child(_minimap)
		_threat = ThreatScript.new()
		add_child(_threat)
	_minimap.set_data(curve, racers, player)
	_threat.car = player
