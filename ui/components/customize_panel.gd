extends Control
# Garage customization board: paint, finish, body kit and underglow. Palette six only.
# Every choice is saved per car and applied to the model behind the panel immediately.

signal changed(cfg)
signal closed

const S = preload("res://ui/components/ui_style.gd")
const Act = preload("res://ui/components/od_action.gd")
const CustomParts = preload("res://vehicle/custom_parts.gd")

const PALETTE: Array = [
	["GOLD", "#D4AF37"], ["BLACK", "#14161A"], ["WHITE", "#F2F2F2"],
	["RED", "#D42A1E"], ["ORANGE", "#E8761A"], ["BLUE", "#1E5AC8"]
]
const FINISH: Array = ["GLOSS", "MATTE", "METALLIC"]
const GLOWS: Array = [
	["OFF", ""], ["GOLD", "#D4AF37"], ["BLUE", "#1E5AC8"],
	["RED", "#D42A1E"], ["ORANGE", "#E8761A"], ["WHITE", "#F2F2F2"]
]

var cfg: Dictionary = {}
var car_id: String = ""
var car_name: String = ""
var _paint_btns: Array = []
var _finish_btns: Array = []
var _kit_btns: Array = []
var _glow_btns: Array = []
var _credits_l: Label

func setup(c_id: String, c_name: String, c: Dictionary) -> void:
	car_id = c_id
	car_name = c_name
	cfg = c.duplicate()

func _ready() -> void:
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(dim)
	var panel: ColorRect = ColorRect.new()
	panel.color = Color(0.055, 0.06, 0.07, 0.98)
	panel.rect_position = Vector2(880, 120)
	panel.rect_size = Vector2(940, 800)
	add_child(panel)
	var v: VBoxContainer = VBoxContainer.new()
	v.rect_position = Vector2(34, 26)
	v.rect_size = Vector2(872, 748)
	v.add_constant_override("separation", 18)
	panel.add_child(v)

	var head: Label = Label.new()
	head.text = "CUSTOMIZE // %s" % car_name.to_upper()
	head.add_font_override("font", S.font(46))
	head.add_color_override("font_color", S.ORANGE_HOT)
	v.add_child(head)
	_credits_l = Label.new()
	_credits_l.add_font_override("font", S.font(24, false))
	_credits_l.add_color_override("font_color", S.CYAN)
	v.add_child(_credits_l)

	_paint_btns = _row(v, "PAINT", PALETTE, "_on_paint")
	_finish_btns = _row(v, "FINISH", [[FINISH[0], "0"], [FINISH[1], "1"], [FINISH[2], "2"]], "_on_finish")
	_kit_btns = _row(v, "BODY KIT", [
		[CustomParts.kit_name(0), "0"], [CustomParts.kit_name(1), "1"], [CustomParts.kit_name(2), "2"]
	], "_on_kit")
	_glow_btns = _row(v, "UNDERGLOW", GLOWS, "_on_glow")

	var close: Button = Act.new()
	close.setup("DONE", "primary")
	close.rect_min_size = Vector2(240, 62)
	close.size_flags_horizontal = 0
	close.connect("pressed", self, "_on_close")
	v.add_child(close)
	_refresh()

func _row(parent: VBoxContainer, label: String, opts: Array, cb: String) -> Array:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_constant_override("separation", 8)
	var l: Label = Label.new()
	l.text = label
	l.rect_min_size = Vector2(150, 50)
	l.add_font_override("font", S.font(26))
	l.add_color_override("font_color", S.TEXT)
	row.add_child(l)
	var btns: Array = []
	for i in range(opts.size()):
		var b: Button = Act.new()
		b.setup(str(opts[i][0]), "outline")
		b.rect_min_size = Vector2(104, 50)
		b.connect("pressed", self, cb, [i])
		row.add_child(b)
		btns.append(b)
	parent.add_child(row)
	return btns

func _refresh() -> void:
	_credits_l.text = "CREDITS  %d      KIT LEVELS COST %d / %d CR" % [
		Progression.get_credits(), CustomParts.kit_cost(1), CustomParts.kit_cost(2)]
	var cur_paint: String = str(cfg.get("paint_hex", "#D4AF37")).to_lower()
	for i in range(_paint_btns.size()):
		var b: Button = _paint_btns[i]
		var on: bool = ("#" + str(PALETTE[i][1]).replace("#", "")).to_lower() == cur_paint
		b.label = ("* " if on else "") + str(PALETTE[i][0])
		b.update()
	var ft: int = int(cfg.get("paint_type", 0))
	for i in range(_finish_btns.size()):
		var b: Button = _finish_btns[i]
		b.label = ("* " if i == ft else "") + FINISH[i]
		b.update()
	var kit: int = int(cfg.get("kit", 0))
	for i in range(_kit_btns.size()):
		var b: Button = _kit_btns[i]
		b.label = ("* " if i == kit else "") + CustomParts.kit_name(i)
		b.disabled = (i > kit and Progression.get_credits() < CustomParts.kit_cost(i))
		b.update()
	var gl: String = str(cfg.get("underglow_hex", "")).to_lower()
	for i in range(_glow_btns.size()):
		var b: Button = _glow_btns[i]
		var hex: String = str(GLOWS[i][1]).to_lower()
		b.label = ("* " if hex == gl else "") + str(GLOWS[i][0])
		b.update()

func _on_paint(i: int) -> void:
	cfg["paint_hex"] = str(PALETTE[i][1])
	_commit()

func _on_finish(i: int) -> void:
	cfg["paint_type"] = i
	_commit()

func _on_kit(i: int) -> void:
	var cur: int = int(cfg.get("kit", 0))
	if i > cur:
		var cost: int = CustomParts.kit_cost(i)
		if Progression.get_credits() < cost:
			return
		Save.data["credits"] = Progression.get_credits() - cost
		Save.save_game()
	cfg["kit"] = i
	_commit()

func _on_glow(i: int) -> void:
	cfg["underglow_hex"] = str(GLOWS[i][1])
	_commit()

func _commit() -> void:
	Progression.save_car_customization(car_id, cfg)
	emit_signal("changed", cfg)
	_refresh()

func _on_close() -> void:
	emit_signal("closed")
	queue_free()
