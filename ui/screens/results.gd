extends Control
# Results: position, stars earned against the event's own rules, rewards.
# Career races score the event and show which rules were met.

const S = preload("res://ui/components/ui_style.gd")
const StarStrip = preload("res://ui/components/star_strip.gd")

onready var header_label: Label = $Margin/VBox/Header
onready var credits_counter: CurrencyCounter = $Margin/VBox/CreditsCounter
onready var xp_counter: CurrencyCounter = $Margin/VBox/XpCounter
onready var retry_btn: Button = $Margin/VBox/Actions/RetryButton
onready var hub_btn: Button = $Margin/VBox/Actions/HubButton
onready var vbox: VBoxContainer = $Margin/VBox

func _ready() -> void:
	var res: Dictionary = Game.last_race_results
	var pos: int = int(res.get("position", 1))
	var total: int = int(res.get("total_racers", 8))
	var rewards: Dictionary = res.get("rewards", {"credits": 1000, "xp": 500, "stars": 3})
	var ev = _event(res)
	var career: bool = bool(rewards.get("career", false)) and ev != null
	var stars: int = int(rewards.get("stars", 1))

	S.float_label(header_label, 56, S.ORANGE)
	S.float_label(credits_counter, 34, S.CYAN)
	S.float_label(xp_counter, 34, S.GREEN)

	var title: String = str(ev.title) if ev != null else "RACE"
	header_label.text = "%s   //   P%d OF %d   ·   %s" % [title.to_upper(), pos, total, _clock(float(res.get("race_time", 0.0)))]
	credits_counter.animate_to(int(rewards.get("credits", 0)), "+CR ")
	xp_counter.animate_to(int(rewards.get("xp", 0)), "+XP ")

	# star strip
	var strip = StarStrip.new()
	strip.set_stars(stars)
	vbox.add_child(strip)
	vbox.move_child(strip, 3)

	# rules met / missed
	var rules_box: VBoxContainer = VBoxContainer.new()
	rules_box.add_constant_override("separation", 6)
	vbox.add_child(rules_box)
	vbox.move_child(rules_box, 4)
	if career:
		var result_stars: Dictionary = {
			"position": pos,
			"stunts": int(res.get("stunts", 0)),
			"takedowns": int(res.get("takedowns", 0)),
			"race_time": float(res.get("race_time", 0.0))
		}
		var earned: int = Progression.evaluate_stars(ev, result_stars)
		for i in range(ev.star_rules.size()):
			var l: Label = Label.new()
			S.float_label(l, 26, S.ORANGE if i < earned else S.MUTED)
			l.text = "%s   %s" % ["MET  " if i < earned else "MISS ", _rule_text(str(ev.star_rules[i]))]
			rules_box.add_child(l)
		var tot: Label = Label.new()
		S.float_label(tot, 24, S.CYAN)
		tot.text = "CAREER STARS  %d" % int(rewards.get("total_stars", 0))
		rules_box.add_child(tot)
	else:
		var l2: Label = Label.new()
		S.float_label(l2, 26, S.MUTED)
		l2.text = "QUICK RACE  ·  STARS ARE SCORED ON THE CAREER BOARD"
		rules_box.add_child(l2)

	retry_btn.setup("RETRY RACE", "primary")
	hub_btn.setup("MAIN HUB", "ghost")
	retry_btn.grab_focus()

func _event(res: Dictionary):
	var id: String = str(res.get("event_id", ""))
	if id == "":
		return null
	var d: Directory = Directory.new()
	if d.open("res://data/events") != OK:
		return null
	d.list_dir_begin(true, true)
	var fn: String = d.get_next()
	while fn != "":
		if fn.ends_with(".tres"):
			var e = load("res://data/events/" + fn)
			if e != null and str(e.id) == id:
				d.list_dir_end()
				return e
		fn = d.get_next()
	d.list_dir_end()
	return null

func _rule_text(rule: String) -> String:
	var parts: PoolStringArray = rule.split(":")
	if parts.size() != 2:
		return rule.to_upper()
	var n: float = float(parts[1])
	match parts[0]:
		"finish":
			return "WIN THE RACE" if int(n) == 1 else "FINISH P%d OR BETTER" % int(n)
		"stunts":
			return "%d STUNTS" % int(n)
		"takedowns":
			return "%d TAKEDOWNS" % int(n)
		"time":
			return "FINISH UNDER %s" % _clock(n)
	return rule.to_upper()

func _clock(t: float) -> String:
	var m: int = int(t) / 60
	var s: float = t - float(m * 60)
	return "%d:%04.1f" % [m, s]

func _on_RetryButton_pressed() -> void:
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_HubButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
