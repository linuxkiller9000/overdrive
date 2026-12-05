extends Control
# Upgrades: the selected car's four stats with per-stage purchase buttons.
# Blur-style dark board, big numbers, palette six only. Logic unchanged.

const S = preload("res://ui/components/ui_style.gd")
const Tuning = preload("res://vehicle/tuning.gd")

var car: CarData
var _bars: Dictionary = {}
var _header_l: Label
var _rank_l: Label
var _back_btn: Button

func _ready() -> void:
	Audio.play_music("res://audio/music/neon_synthwave_house.ogg")
	car = load(Game.selected_car_path) as CarData
	if car == null:
		car = load("res://data/cars/vortex_rs.tres") as CarData
	_build()
	_refresh()
	_back_btn.grab_focus()

func _mk_label(parent: Container, text: String, size: int, col: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_font_override("font", S.font(size))
	l.add_color_override("font_color", col)
	parent.add_child(l)
	return l

func _build() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07, 1.0)
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	margin.add_constant_override("margin_left", 96)
	margin.add_constant_override("margin_right", 96)
	margin.add_constant_override("margin_top", 54)
	margin.add_constant_override("margin_bottom", 48)
	add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_constant_override("separation", 22)
	margin.add_child(root)

	_header_l = _mk_label(root, "", 56, S.ORANGE_HOT)
	_rank_l = _mk_label(root, "", 30, S.CYAN)

	var bars_box: VBoxContainer = VBoxContainer.new()
	bars_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bars_box.add_constant_override("separation", 14)
	root.add_child(bars_box)

	for spec in Tuning.PARTS:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_constant_override("separation", 24)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bar: StatBar = StatBar.new()
		bar.stat_label = str(spec["label"])
		row.add_child(bar)
		var btn: Button = Button.new()
		btn.rect_min_size = Vector2(360, 58)
		btn.add_font_override("font", S.font(26))
		btn.add_color_override("font_color", S.TEXT)
		btn.add_color_override("font_color_hover", S.ORANGE_HOT)
		btn.add_color_override("font_color_focus", S.ORANGE_HOT)
		btn.add_color_override("font_color_disabled", S.MUTED)
		btn.set_script(preload("res://ui/components/OdButton.gd"))
		btn.connect("pressed", self, "_on_upgrade_pressed", [spec["key"]])
		row.add_child(btn)
		bars_box.add_child(row)
		_bars[spec["key"]] = {"bar": bar, "btn": btn, "max": int(spec["max"]), "blurb": str(spec["blurb"])}

	_back_btn = Button.new()
	_back_btn.text = "BACK TO GARAGE"
	_back_btn.rect_min_size = Vector2(320, 64)
	_back_btn.size_flags_horizontal = 0   # keep the 320px pill, don't fill the row
	_back_btn.add_font_override("font", S.font(28))
	_back_btn.add_color_override("font_color", S.TEXT)
	_back_btn.add_color_override("font_color_hover", S.ORANGE_HOT)
	_back_btn.add_color_override("font_color_focus", S.ORANGE_HOT)
	_back_btn.set_script(preload("res://ui/components/OdButton.gd"))
	_back_btn.connect("pressed", self, "_on_BackButton_pressed")
	root.add_child(_back_btn)

func _refresh() -> void:
	_header_l.text = "TUNING // %s  |  CREDITS: %d" % [str(car.display_name).to_upper(), Progression.get_credits()]
	_rank_l.text = "EFFECTIVE RANK: %d (CLASS %s)" % [Progression.get_effective_rank(car), car.car_class]
	for k in _bars.keys():
		var stg: int = Progression.get_upgrade_stage(car.id, k)
		var mx: int = int(_bars[k]["max"])
		var per: float = 100.0 / float(max(1, mx))
		var cur_v: float = float(stg) * per
		var next_v: float = float(min(stg + 1, mx)) * per
		_bars[k]["bar"].set_values(cur_v, next_v)
		var cost: int = Progression.get_upgrade_cost(stg)
		var b: Button = _bars[k]["btn"]
		b.text = "MAXED" if cost < 0 else ("STAGE %d > %d   %d CR" % [stg, stg + 1, cost])
		b.disabled = (cost < 0 or Progression.get_credits() < cost)

func _on_upgrade_pressed(stat_key: String) -> void:
	if Progression.purchase_upgrade(car.id, stat_key):
		Audio.play_ui_click()
		_refresh()

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	var back: String = Game.tune_return
	Game.tune_return = ""
	if back != "" and ResourceLoader.exists(back):
		SceneLoader.change_scene(back)
	else:
		SceneLoader.change_scene("res://ui/screens/Garage.tscn")
