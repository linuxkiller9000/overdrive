extends Node

const MIN_GL_MAJOR: int = 2
const MIN_GL_MINOR: int = 1

var is_gles2: bool = false
var driver_name: String = ""
var adapter_name: String = ""
var adapter_vendor: String = ""
var gl_version_supported: bool = true

func _ready() -> void:
	var driver_id: int = OS.get_current_video_driver()
	is_gles2 = (driver_id == OS.VIDEO_DRIVER_GLES2)
	driver_name = OS.get_video_driver_name(driver_id)
	adapter_name = VisualServer.get_video_adapter_name()
	adapter_vendor = VisualServer.get_video_adapter_vendor()
	if VisualServer.has_method("get_video_adapter_api_version"):
		print("[GLCheck] GL API version string: %s" % str(VisualServer.get_video_adapter_api_version()))

	var gl_override: String = OS.get_environment("MESA_GL_VERSION_OVERRIDE")
	if gl_override != "":
		gl_version_supported = is_gl_version_supported(gl_override)
	else:
		# Godot 3.6 GLES2 requires OpenGL 2.1+; if adapter string reports an explicit older GL version, catch it.
		gl_version_supported = not _looks_below_gl21(adapter_name)

	print("[GLCheck] OS.get_current_video_driver() == OS.VIDEO_DRIVER_GLES2: %s" % str(is_gles2))
	print("[GLCheck] VideoDriver=%s | Vendor=%s | Adapter=%s | Override=%s" % [
		driver_name, adapter_vendor, adapter_name, gl_override if gl_override != "" else "none"
	])

	if not gl_version_supported:
		push_error("[GLCheck] Unsupported OpenGL version (< 2.1). OVERDRIVE requires OpenGL 2.1 or newer.")
		call_deferred("_show_gl_error_dialog")

static func parse_gl_version(version_str: String) -> Vector2:
	var cleaned: String = version_str.strip_edges()
	var parts: PoolStringArray = cleaned.split(" ", false)
	if parts.size() == 0:
		return Vector2(-1.0, -1.0)
	var nums: PoolStringArray = parts[0].split(".", false)
	if nums.size() < 2:
		return Vector2(-1.0, -1.0)
	if not nums[0].is_valid_integer() or not nums[1].is_valid_integer():
		return Vector2(-1.0, -1.0)
	return Vector2(float(int(nums[0])), float(int(nums[1])))

static func is_gl_version_supported(version_str: String) -> bool:
	var ver: Vector2 = parse_gl_version(version_str)
	if ver.x < 0.0:
		return false
	if int(ver.x) > MIN_GL_MAJOR:
		return true
	if int(ver.x) == MIN_GL_MAJOR and int(ver.y) >= MIN_GL_MINOR:
		return true
	return false

func _looks_below_gl21(adapter: String) -> bool:
	var lower: String = adapter.to_lower()
	return lower.find("opengl 1.") != -1 or lower.find("opengl 2.0") != -1

func _show_gl_error_dialog() -> void:
	var dialog: AcceptDialog = AcceptDialog.new()
	dialog.window_title = "OVERDRIVE - Unsupported Graphics Driver"
	dialog.dialog_text = "OpenGL 2.1 or newer is required to run OVERDRIVE.\nDetected driver: %s (%s)\nPlease update your graphics drivers." % [
		driver_name, adapter_name
	]
	dialog.connect("confirmed", self, "_on_gl_error_confirmed")
	get_tree().root.add_child(dialog)
	dialog.popup_centered()

func _on_gl_error_confirmed() -> void:
	get_tree().quit(1)
