extends Control

onready var start_btn: Button = $Margin/VBox/Actions/StartButton

func _ready() -> void:
	start_btn.grab_focus()

func _on_StartButton_pressed() -> void:
	SceneLoader.change_scene("res://race/Race.tscn", true)

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
