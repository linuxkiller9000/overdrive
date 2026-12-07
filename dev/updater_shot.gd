extends Node
# Dev rig: runs the real main menu and photographs the updater card.
# First launch (no patch installed): waits for the GitHub check, shoots the
# "patch available" card, then downloads it and shoots again.
# Second launch (patch installed): shoots the menu so the applied patch shows.
var _n: int = 0
var _phase: String = "wait"
var _menu: Control = null
var _shot_ready: bool = false
var _dl_done: bool = false

func _ready() -> void:
	print("[rig] installed_tag='%s' state='%s'" % [Updater.installed_tag, Updater.state])
	_menu = (load("res://ui/screens/MainMenu.tscn") as PackedScene).instance()
	add_child(_menu)

func _shot(path: String) -> void:
	var img: Image = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(path)
	print("[rig] shot %s" % path)

func _process(_d: float) -> void:
	_n += 1
	if _n < 30:
		return
	if Updater.installed_tag != "":
		if _n == 40:
			_shot("/tmp/updater_applied.png")
			get_tree().quit()
		return
	if not _shot_ready and Updater.state == "ready":
		_shot("/tmp/updater_ready.png")
		_shot_ready = true
		print("[rig] available %s %d bytes %s" % [Updater.available_tag, Updater.available_bytes, Updater.available_url])
		Updater.download()
		return
	if not _shot_ready and (Updater.state == "failed" or Updater.state == "idle") and _n > 400:
		print("[rig] no update: state=%s msg=%s" % [Updater.state, Updater.message])
		_shot("/tmp/updater_none.png")
		get_tree().quit()
		return
	if _shot_ready and Updater.state == "downloaded":
		if not _dl_done:
			_dl_done = true
			_shot("/tmp/updater_done.png")
			print("[rig] downloaded, state=%s msg=%s" % [Updater.state, Updater.message])
			get_tree().quit()
		return
	if _shot_ready and Updater.state == "failed":
		print("[rig] download failed: %s" % Updater.message)
		_shot("/tmp/updater_fail.png")
		get_tree().quit()
