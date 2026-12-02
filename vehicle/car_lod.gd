class_name CarLOD
extends Spatial

export(NodePath) var lod0_path: NodePath
export(NodePath) var lod1_path: NodePath
export(NodePath) var lod2_path: NodePath

var _lod0: Spatial
var _lod1: Spatial
var _lod2: Spatial

func _ready() -> void:
	_lod0 = get_node_or_null(lod0_path) as Spatial
	_lod1 = get_node_or_null(lod1_path) as Spatial
	_lod2 = get_node_or_null(lod2_path) as Spatial

func _process(_delta: float) -> void:
	var cam: Camera = get_viewport().get_camera()
	if cam == null:
		return
	var dist: float = global_transform.origin.distance_to(cam.global_transform.origin)
	if _lod0 != null:
		_lod0.visible = dist < 35.0
	if _lod1 != null:
		_lod1.visible = dist >= 35.0 and dist < 95.0
	if _lod2 != null:
		_lod2.visible = dist >= 95.0
