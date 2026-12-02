extends Control

const CHAPTERS: Array = [
	{"id": "ch1", "title": "CHAPTER 1: STREET IGNITION (CLASS D)", "stars_req": 0, "rank": 1250, "skill": 0, "track": "res://data/tracks/neon_district_a.tres", "bp_car": "cobalt_zx", "bp_req": 10},
	{"id": "ch2", "title": "CHAPTER 2: NEON UNDERGROUND (CLASS C)", "stars_req": 3, "rank": 1850, "skill": 1, "track": "res://data/tracks/rainy_downtown_a.tres", "bp_car": "lynx_coupe", "bp_req": 15},
	{"id": "ch3", "title": "CHAPTER 3: RAIN & THUNDER (CLASS B)", "stars_req": 6, "rank": 2450, "skill": 1, "track": "res://data/tracks/rainy_downtown_b.tres", "bp_car": "talon_r", "bp_req": 25},
	{"id": "ch4", "title": "CHAPTER 4: SUNSET APEX (CLASS A)", "stars_req": 9, "rank": 3250, "skill": 2, "track": "res://data/tracks/coastal_sunset_a.tres", "bp_car": "zenith_gt3", "bp_req": 35}
]

onready var chapter_row: HBoxContainer = $Margin/VBox/Scroll/ChapterRow
onready var stars_label: Label = $Margin/VBox/Header/StarsLabel
onready var back_btn: Button = $Margin/VBox/Footer/BackButton

func _ready() -> void:
	var total_stars: int = Progression.get_total_career_stars()
	stars_label.text = "CAREER STARS: %d / 12" % total_stars
	var first_btn: Button = null

	for ch in CHAPTERS:
		var unlocked: bool = total_stars >= int(ch["stars_req"])
		var btn: Button = Button.new()
		btn.rect_min_size = Vector2(390, 220)
		btn.disabled = not unlocked
		var earned: int = int(Save.data.get("career_stars", {}).get(ch["id"], 0))
		btn.text = "%s\nRECOMMENDED RANK: %d\nSTARS: %d / 3\n%s" % [
			ch["title"], int(ch["rank"]), earned,
			"PLAY EVENT" if unlocked else ("REQUIRES %d STARS" % int(ch["stars_req"]))
		]
		btn.connect("pressed", self, "_on_chapter_pressed", [ch])
		chapter_row.add_child(btn)
		if first_btn == null and unlocked:
			first_btn = btn

	if first_btn != null:
		first_btn.grab_focus()
	else:
		back_btn.grab_focus()

func _on_chapter_pressed(ch: Dictionary) -> void:
	Audio.play_ui_click()
	Game.selected_track_path = str(ch["track"])
	SceneLoader.change_scene("res://ui/screens/PreRace.tscn")

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
