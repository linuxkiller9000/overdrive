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
	nitro_bar.max_value = car.nitro.capacity
	nitro_bar.value = car.nitro.amount
	wrong_way_label.visible = wrong_way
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
