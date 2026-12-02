extends Control

onready var header_lbl: Label = $Margin/VBox/Header
onready var rank_lbl: Label = $Margin/VBox/RankLabel
onready var bars_box: VBoxContainer = $Margin/VBox/BarsBox
onready var back_btn: Button = $Margin/VBox/Footer/BackButton

var car: CarData
var _bars: Dictionary = {}

func _ready() -> void:
	car = load(Game.selected_car_path) as CarData
	if car == null:
		car = load("res://data/cars/vortex_rs.tres") as CarData
	for spec in [
		{"key": "top_speed", "label": "TOP SPEED", "base": car.stat_top_speed},
		{"key": "acceleration", "label": "ACCELERATION", "base": car.stat_acceleration},
		{"key": "handling", "label": "HANDLING", "base": car.stat_handling},
		{"key": "nitro", "label": "NITRO", "base": car.stat_nitro}
	]:
		var row: HBoxContainer = HBoxContainer.new()
		var bar: StatBar = StatBar.new()
		bar.stat_label = spec["label"]
		row.add_child(bar)
		var btn: Button = Button.new()
		btn.rect_min_size = Vector2(220, 36)
		btn.connect("pressed", self, "_on_upgrade_pressed", [spec["key"]])
		row.add_child(btn)
		bars_box.add_child(row)
		_bars[spec["key"]] = {"bar": bar, "btn": btn, "base": float(spec["base"])}
	_refresh()
	back_btn.grab_focus()

func _refresh() -> void:
	header_lbl.text = "UPGRADES // %s | CREDITS: %d" % [car.display_name, Progression.get_credits()]
	rank_lbl.text = "EFFECTIVE RANK: %d (CLASS %s)" % [Progression.get_effective_rank(car), car.car_class]
	for k in _bars.keys():
		var stg: int = Progression.get_upgrade_stage(car.id, k)
		var base_v: float = float(_bars[k]["base"])
		var cur_v: float = base_v + stg * 3.0
		var next_v: float = cur_v + (3.0 if stg < Progression.MAX_UPGRADE_STAGE else 0.0)
		_bars[k]["bar"].set_values(cur_v, next_v)
		var cost: int = Progression.get_upgrade_cost(stg)
		var b: Button = _bars[k]["btn"]
		b.text = "MAXED" if cost < 0 else ("STAGE %d -> %d (%d CR)" % [stg, stg + 1, cost])
		b.disabled = (cost < 0 or Progression.get_credits() < cost)

func _on_upgrade_pressed(stat_key: String) -> void:
	if Progression.purchase_upgrade(car.id, stat_key):
		Audio.play_ui_click()
		_refresh()

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/Garage.tscn")
