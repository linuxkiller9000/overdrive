extends Control

onready var driver_badge: Label = $SafeMargin/VBox/Footer/DriverBadge
onready var stats_label: Label = $SafeMargin/VBox/Header/PlayerStats
onready var quick_race_btn: Button = $SafeMargin/VBox/MenuButtons/QuickRaceButton
onready var turntable: Spatial = $GarageBackdrop/Viewport/GarageStage/CarTurntable

func _ready() -> void:
	driver_badge.text = "DRIVER: %s | ADAPTER: %s" % [GLCheck.driver_name, GLCheck.adapter_name]
	stats_label.text = "LVL %d  |  XP %d  |  CR %d" % [
		Progression.get_level(), Progression.get_xp(), Progression.get_credits()
	]
	quick_race_btn.grab_focus()
	Audio.play_music("res://audio/music/menu_neon_pulse.wav")
	print("[MainMenu] Phase 1 Main Hub ready.")
	if Game.is_smoke_test:
		print("[MainMenu] Smoke test passed. Exiting cleanly.")
		var timer: SceneTreeTimer = get_tree().create_timer(0.5)
		timer.connect("timeout", self, "_on_smoke_exit")
	elif Game.is_auto_race_test:
		SceneLoader.change_scene("res://race/Race.tscn")

func _process(delta: float) -> void:
	if turntable != null:
		turntable.rotate_y(delta * 0.35)

func _on_smoke_exit() -> void:
	get_tree().quit(0)

func _on_QuickRaceButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/PreRace.tscn")

func _on_GarageButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/Garage.tscn")

func _on_SettingsButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/SettingsScreen.tscn")

func _on_QuitButton_pressed() -> void:
	get_tree().quit(0)

func _on_CareerButton_pressed() -> void:
	SceneLoader.change_scene("res://ui/screens/CareerMap.tscn")
