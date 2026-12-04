extends Node

signal load_progress(ratio)

var _target_scene: String = ""
var _loader: ResourceInteractiveLoader = null
var _transition_layer: CanvasLayer = null
var _wipe_rect: ColorRect = null
# a second tap (RESTART twice, QUIT then RESTART) while a change is under way used to start a
# second load of the same scene, which the engine rejects and then crashes on
var _busy_since: int = -1
const BUSY_TIMEOUT_MS: int = 15000

func _ready() -> void:
	set_process(false)
	_build_transition_overlay()

func _build_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 100
	add_child(_transition_layer)

	_wipe_rect = ColorRect.new()
	_wipe_rect.anchor_right = 1.0
	_wipe_rect.anchor_bottom = 1.0
	_wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe_rect.color = Color("#0A0F1E")
	_wipe_rect.modulate.a = 0.0
	if ResourceLoader.exists("res://shaders/screen_transition_gles2.shader"):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load("res://shaders/screen_transition_gles2.shader")
		mat.set_shader_param("progress", 0.0)
		_wipe_rect.material = mat
	_transition_layer.add_child(_wipe_rect)

func is_busy() -> bool:
	return _busy_since >= 0 and OS.get_ticks_msec() - _busy_since < BUSY_TIMEOUT_MS

func _done() -> void:
	_busy_since = -1

func change_scene(scene_path: String, use_loading_screen: bool = false) -> void:
	if is_busy():
		push_warning("[SceneLoader] change to %s ignored, a change is already under way" % scene_path)
		return
	_busy_since = OS.get_ticks_msec()
	_target_scene = scene_path
	var tween: SceneTreeTween = create_tween()
	if _wipe_rect.material is ShaderMaterial:
		_wipe_rect.modulate.a = 1.0
		tween.tween_method(self, "_set_wipe_progress", 0.0, 1.0, 0.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(_wipe_rect, "modulate:a", 1.0, 0.25)
	if use_loading_screen:
		tween.tween_callback(self, "_start_interactive_load")
	else:
		tween.tween_callback(self, "_switch_direct")

func _set_wipe_progress(v: float) -> void:
	if _wipe_rect.material is ShaderMaterial:
		_wipe_rect.material.set_shader_param("progress", v)

func _switch_direct() -> void:
	var err: int = get_tree().change_scene(_target_scene)
	if err != OK:
		push_error("[SceneLoader] Failed to change scene to %s (err=%d)" % [_target_scene, err])
	call_deferred("_done")
	_fade_out_wipe()

func _start_interactive_load() -> void:
	get_tree().change_scene("res://ui/screens/LoadingScreen.tscn")
	_loader = ResourceLoader.load_interactive(_target_scene)
	if _loader == null:
		_switch_direct()
		return
	set_process(true)
	_fade_out_wipe()

func _process(_delta: float) -> void:
	if _loader == null:
		set_process(false)
		return
	var err: int = _loader.poll()
	if err == ERR_FILE_EOF:
		var packed: PackedScene = _loader.get_resource() as PackedScene
		_loader = null
		set_process(false)
		emit_signal("load_progress", 1.0)
		if packed != null:
			get_tree().change_scene_to(packed)
		_done()
	elif err == OK:
		var ratio: float = float(_loader.get_stage()) / max(1.0, float(_loader.get_stage_count()))
		emit_signal("load_progress", ratio)
	else:
		push_error("[SceneLoader] Interactive load error %d" % err)
		_loader = null
		set_process(false)
		_done()

func _fade_out_wipe() -> void:
	var tween: SceneTreeTween = create_tween()
	if _wipe_rect.material is ShaderMaterial:
		tween.tween_method(self, "_set_wipe_progress", 1.0, 0.0, 0.25).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	else:
		tween.tween_property(_wipe_rect, "modulate:a", 0.0, 0.25)
