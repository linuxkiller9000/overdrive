extends Control

onready var header_label: Label = $Margin/VBox/Header
onready var credits_counter: CurrencyCounter = $Margin/VBox/CreditsCounter
onready var xp_counter: CurrencyCounter = $Margin/VBox/XpCounter
onready var retry_btn: Button = $Margin/VBox/Actions/RetryButton

func _ready() -> void:
	var res: Dictionary = Game.last_race_results
	var pos: int = int(res.get("position", 1))
	var total: int = int(res.get("total_racers", 8))
	var rewards: Dictionary = res.get("rewards", {"credits": 1000, "xp": 500, "stars": 3})
	header_label.text = "FINISHED P%d / %d  |  STARS: %d/3" % [pos, total, int(rewards.get("stars", 1))]
	credits_counter.animate_to(int(rewards.get("credits", 0)), "+CR ")
	xp_counter.animate_to(int(rewards.get("xp", 0)), "+XP ")
	retry_btn.grab_focus()

func _on_RetryButton_pressed() -> void:
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_HubButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
