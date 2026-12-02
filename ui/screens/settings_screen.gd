extends Control

onready var preset_btn: OptionButton = $Margin/VBox/PresetRow/PresetOption
onready var vsync_chk: CheckBox = $Margin/VBox/VsyncCheck
onready var blur_chk: CheckBox = $Margin/VBox/BlurCheck
onready var shake_chk: CheckBox = $Margin/VBox/ShakeCheck
onready var assist_chk: CheckBox = $Margin/VBox/AssistCheck
onready var back_btn: Button = $Margin/VBox/Actions/BackButton

var respawn_chk: CheckBox

func _ready() -> void:
	preset_btn.add_item("Low (GL 2.1 / 720p)", Settings.PRESET_LOW)
	preset_btn.add_item("Medium (1080p)", Settings.PRESET_MEDIUM)
	preset_btn.add_item("High (1080p)", Settings.PRESET_HIGH)
	preset_btn.select(Settings.quality_preset)
	vsync_chk.pressed = Settings.vsync
	blur_chk.pressed = Settings.motion_blur
	shake_chk.pressed = Settings.camera_shake
	assist_chk.pressed = Settings.assist_mode
	respawn_chk = CheckBox.new()
	respawn_chk.text = "Respawn after destruction (off = destroyed means out of the race)"
	respawn_chk.pressed = Settings.respawn_after_destroy
	assist_chk.get_parent().add_child(respawn_chk)
	assist_chk.get_parent().move_child(respawn_chk, assist_chk.get_index() + 1)
	back_btn.grab_focus()

func _on_ApplyButton_pressed() -> void:
	Settings.quality_preset = preset_btn.get_selected_id()
	Settings.vsync = vsync_chk.pressed
	Settings.motion_blur = blur_chk.pressed
	Settings.camera_shake = shake_chk.pressed
	Settings.assist_mode = assist_chk.pressed
	Settings.respawn_after_destroy = respawn_chk.pressed
	Settings.apply_settings()
	Settings.save_settings()

func _on_BackButton_pressed() -> void:
	Audio.play_ui_back()
	SceneLoader.change_scene("res://ui/screens/MainMenu.tscn")

func _on_ControllerButton_pressed() -> void:
	Audio.play_ui_click()
	SceneLoader.change_scene("res://ui/screens/ControllerSettings.tscn")
