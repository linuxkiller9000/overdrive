extends Control

onready var logo_container: Control = $CenterContainer/VBoxContainer
onready var status_label: Label = $CenterContainer/VBoxContainer/StatusLabel

func _ready() -> void:
	logo_container.modulate.a = 0.0
	status_label.text = "RENDERER: %s | GLES2: %s" % [GLCheck.driver_name, str(GLCheck.is_gles2)]
	var tween: SceneTreeTween = create_tween()
	tween.tween_property(logo_container, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6 if Game.is_smoke_test else 1.4)
	tween.tween_callback(self, "_go_to_main_menu")

func _go_to_main_menu() -> void:
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")
