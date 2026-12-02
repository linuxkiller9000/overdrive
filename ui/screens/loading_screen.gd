extends Control

onready var bar: ProgressBar = $Center/VBox/ProgressBar

func _ready() -> void:
	SceneLoader.connect("load_progress", self, "_on_progress")

func _on_progress(ratio: float) -> void:
	bar.value = ratio * 100.0
