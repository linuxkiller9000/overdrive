extends Control
# Garage customization board: paint, finish, body kit and underglow. Palette six only.
# Every choice is saved per car and applied to the model behind the panel immediately.
#
# Layout: one group per row, the group label above its option chips, so six options fit
# across a 1280-wide card without clipping. The card is sized in the garage's 1920x1080
# design space and letterboxes with the rest of the screen on a phone.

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

const CARD_POS: Vector2 = Vector2(280, 190)
const CARD_SIZE: Vector2 = Vector2(1360, 700)
const CHIP_SIZE: Vector2 = Vector2(200, 62)

var cfg: Dictionary = {}
var car_id: String = ""
var car_name: String = ""
var _chips: Dictionary = {}     # group -> Array of buttons
var _credits_l: Label

func setup(c_id: String, c_name: String, c: Dictionary) -> void:
	car_id = c_id
	car_name = c_name
	cfg = c.duplicate()

func _ready() -> void:
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.80)
	dim.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	add_child(dim)
	var card: ColorRect = ColorRect.new()
	card.color = Color(0.055, 0.06, 0.07, 1.0)
	card.rect_position = CARD_POS
	card.rect_size = CARD_SIZE
	add_child(card)
	var edge: ColorRect = ColorRect.new()
	edge.color = S.ORANGE_HOT
	edge.rect_position = CARD_POS + Vector2(0, 0)
	edge.rect_size = Vector2(CARD_SIZE.x, 3)
	add_child(edge)

	var v: VBoxContainer = VBoxContainer.new()
	v.rect_position = CARD_POS + Vector2(44, 34)
	v.rect_size = CARD_SIZE - Vector2(88, 60)
	v.add_constant_override("separation", 16)
	add_child(v)

	var head: Label = Label.new()
	head.text = "CUSTOMIZE // %s" % car_name.to_upper()
	head.add_font_override("font", S.font(44))
	head.add_color_override("font_color", S.ORANGE_HOT)
	v.add_child(head)
	_credits_l = Label.new()
	_credits_l.add_font_override("font", S.font(22, false))
	_credits_l.add_color_override("font_color", S.CYAN)
	v.add_child(_credits_l)

	_chips["paint"] = _group(v, "PAINT", PALETTE, "_on_paint")
	_chips["finish"] = _group(v, "FINISH", [[FINISH[0], "0"], [FINISH[1], "1"], [FINISH[2], "2"]], "_on_finish")
	_chips["kit"] = _group(v, "BODY KIT", [
		[CustomParts.kit_name(0), "0"], [CustomParts.kit_name(1), "1"], [CustomParts.kit_name(2), "2"]
	], "_on_kit")
	_chips["glow"] = _group(v, "UNDERGLOW", GLOWS, "_on_glow")

	var close: Button = Act.new()
	close.setup("DONE", "primary")
	close.rect_min_size = Vector2(260, 66)
	close.size_flags_horizontal = 0
	close.connect("pressed", self, "_on_close")
	v.add_child(close)
	_refresh()

func _group(parent: VBoxContainer, label: String, opts: Array, cb: String) -> Array:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_constant_override("separation", 8)
	var l: Label = Label.new()
	l.text = label
	l.add_font_override("font", S.font(24))
	l.add_color_override("font_color", S.TEXT)
	box.add_child(l)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_constant_override("separation", 10)
	box.add_child(row)
	var out: Array = []
	for i in range(opts.size()):
		var b: Button = Button.new()
		b.rect_min_size = CHIP_SIZE
		b.size_flags_horizontal = 0
		b.focus_mode = Control.FOCUS_ALL
		b.add_font_override("font", S.font(24))
		b.connect("pressed", self, cb, [i])
		row.add_child(b)
		out.append(b)
	parent.add_child(box)
	return out

func _style_chip(b: Button, on: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.13, 0.06, 1.0) if on else Color(0.10, 0.10, 0.11, 1.0)
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = S.ORANGE_HOT if on else Color(0.30, 0.31, 0.34, 1.0)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	b.add_stylebox_override("normal", sb)
	b.add_stylebox_override("hover", sb)
	b.add_stylebox_override("pressed", sb)
	b.add_stylebox_override("focus", sb)
	b.add_color_override("font_color", S.ORANGE_HOT if on else S.TEXT)
	b.add_color_override("font_color_hover", S.ORANGE_HOT)
	b.add_color_override("font_color_focus", S.ORANGE_HOT)
	b.add_color_override("font_color_disabled", Color(0.45, 0.45, 0.47, 1.0))

func _refresh() -> void:
	_credits_l.text = "CREDITS  %d        KIT LEVELS  %d / %d CR" % [
		Progression.get_credits(), CustomParts.kit_cost(1), CustomParts.kit_cost(2)]
	var cur_paint: String = str(cfg.get("paint_hex", "#D4AF37")).to_lower()
	for i in range(_chips["paint"].size()):
		var b: Button = _chips["paint"][i]
		var on: bool = ("#" + str(PALETTE[i][1]).replace("#", "")).to_lower() == cur_paint
		b.text = str(PALETTE[i][0])
		_style_chip(b, on)
	var ft: int = int(cfg.get("paint_type", 0))
	for i in range(_chips["finish"].size()):
		var b: Button = _chips["finish"][i]
		b.text = FINISH[i]
		_style_chip(b, i == ft)
	var kit: int = int(cfg.get("kit", 0))
	for i in range(_chips["kit"].size()):
		var b: Button = _chips["kit"][i]
		b.text = CustomParts.kit_name(i)
		b.disabled = (i > kit and Progression.get_credits() < CustomParts.kit_cost(i))
		_style_chip(b, i == kit)
	var gl: String = str(cfg.get("underglow_hex", "")).to_lower()
	for i in range(_chips["glow"].size()):
		var b: Button = _chips["glow"][i]
		b.text = str(GLOWS[i][0])
		_style_chip(b, str(GLOWS[i][1]).to_lower() == gl)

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
