extends Node
# In-game updater.
#
# A release can ship a small .pck next to the APK holding only the scripts,
# scenes and data that changed since the previous release. At startup this
# autoload mounts the last downloaded patch with ProjectSettings.load_resource_pack()
# BEFORE any other autoload instantiates, so patched files win over the copies
# baked into the APK.
#
# What a patch can never fix: the engine build, the Android manifest and its
# permissions, native plugins, and any new art or audio (those files are too big
# for a patch and are not in it). Those still need a fresh APK install.

const REPO: String = "linuxkiller9000/overdrive"
const API_LATEST: String = "https://api.github.com/repos/" + REPO + "/releases/latest"
const PATCH_PREFIX: String = "overdrive-patch-"
const PATCH_DIR: String = "user://patches"
const STATE_PATH: String = "user://patches/state.json"

# Bumped by the release script (tools/release.sh). The updater only offers a
# patch whose version is newer than this.
const APP_VERSION: String = "0.7.18"

var installed_file: String = ""
var installed_tag: String = ""
var installed_bytes: int = 0

var available_tag: String = ""
var available_name: String = ""
var available_bytes: int = 0
var available_url: String = ""
var available_notes: String = ""

# idle | checking | ready | downloading | downloaded | failed
var state: String = "idle"
var progress: float = 0.0
var message: String = ""

var _http: HTTPRequest = null

signal changed

func _init() -> void:
	_apply_installed()

func _apply_installed() -> void:
	# Editor runs never take a patch. Mounting a pack makes res:// enumerate from the
	# pack instead of the project, so an unpacked project would lose every directory
	# the patch does not contain (the test suite vanished this way). Exported builds
	# keep their own pack as the primary one.
	if OS.has_feature("editor"):
		return
	var d: Dictionary = _read_json(STATE_PATH)
	if d.empty():
		return
	var name: String = String(d.get("file", ""))
	var bytes: int = int(d.get("bytes", 0))
	if name == "":
		return
	var path: String = PATCH_DIR + "/" + name
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		return
	var got: int = f.get_len()
	f.close()
	if bytes > 0 and got != bytes:
		push_warning("[Updater] %s is %d bytes, expected %d - not mounted" % [name, got, bytes])
		return
	if not ProjectSettings.load_resource_pack(path, true):
		push_warning("[Updater] could not mount %s" % path)
		return
	installed_file = name
	installed_tag = String(d.get("tag", ""))
	installed_bytes = got
	print("[Updater] mounted patch %s (%s, %d bytes)" % [name, installed_tag, got])
	# One line of evidence that the rest of the game data is still visible with a
	# patch on top: the pack must not hide the directories it does not contain.
	print("[Updater] res://data entries=%d ui/screens entries=%d" % [_count("res://data"), _count("res://ui/screens")])

func _count(path: String) -> int:
	var dir: Directory = Directory.new()
	if dir.open(path) != OK:
		return -1
	dir.list_dir_begin(true, true)
	var n: int = 0
	while true:
		var f: String = dir.get_next()
		if f == "":
			break
		n += 1
	dir.list_dir_end()
	return n

# Ask GitHub for the newest release and see whether it carries a patch we do
# not have yet. Safe to call on every menu load: it is one small JSON request.
func check_for_update() -> void:
	if state == "downloading" or state == "downloaded":
		return
	state = "checking"
	message = ""
	_emit()
	var http: HTTPRequest = _request_node()
	var err: int = http.request(API_LATEST, ["User-Agent: OVERDRIVE-updater", "Accept: application/vnd.github+json"])
	if err != OK:
		_fail("could not reach GitHub (%d)" % err)

func download() -> void:
	if available_url == "":
		return
	state = "downloading"
	progress = 0.0
	message = ""
	_emit()
	var dir: Directory = Directory.new()
	if not dir.dir_exists(PATCH_DIR):
		dir.make_dir_recursive(PATCH_DIR)
	var http: HTTPRequest = _request_node()
	http.download_file = PATCH_DIR + "/" + available_name
	var err: int = http.request(available_url, ["User-Agent: OVERDRIVE-updater"])
	if err != OK:
		_fail("download did not start (%d)" % err)

# Called from the menu after a finished download: remember the file so the next
# launch mounts it.
func _on_download_finished() -> void:
	var path: String = PATCH_DIR + "/" + available_name
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		_fail("download did not save")
		return
	var got: int = f.get_len()
	f.close()
	if available_bytes > 0 and got != available_bytes:
		_fail("download is %d bytes, release says %d" % [got, available_bytes])
		return
	var st: File = File.new()
	if st.open(STATE_PATH, File.WRITE) != OK:
		_fail("could not save updater state")
		return
	st.store_string(to_json({"file": available_name, "tag": available_tag, "bytes": got}))
	st.close()
	state = "downloaded"
	progress = 1.0
	message = "Restart OVERDRIVE to apply"
	_emit()

func _request_node() -> HTTPRequest:
	if _http != null and _http.is_inside_tree():
		_http.cancel_request()
		return _http
	_http = HTTPRequest.new()
	_http.use_threads = true
	add_child(_http)
	_http.connect("request_completed", self, "_on_request_completed")
	return _http

func _process(_delta: float) -> void:
	if state == "downloading" and _http != null:
		var total: int = _http.get_downloaded_bytes()
		var body: int = _http.get_body_size()
		if body > 0:
			var p: float = clamp(float(total) / float(body), 0.0, 1.0)
			if abs(p - progress) > 0.01:
				progress = p
				_emit()

func _on_request_completed(result: int, code: int, _headers: PoolStringArray, body: PoolByteArray) -> void:
	if state == "downloading":
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_fail("download failed (result %d, HTTP %d)" % [result, code])
			return
		_on_download_finished()
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("GitHub did not answer (result %d)" % result)
		return
	if code == 404:
		state = "idle"
		_emit()
		return
	if code != 200:
		_fail("GitHub answered HTTP %d" % code)
		return
	var d = parse_json(body.get_string_from_utf8())
	if not d is Dictionary:
		_fail("release list was not readable")
		return
	var tag: String = String(d.get("tag_name", ""))
	var assets = d.get("assets", [])
	if not assets is Array:
		_fail("release had no assets")
		return
	var found: Dictionary = {}
	for a in assets:
		if not a is Dictionary:
			continue
		var n: String = String(a.get("name", ""))
		if n.begins_with(PATCH_PREFIX) and n.ends_with(".pck"):
			found = a
			break
	if found.empty():
		state = "idle"
		message = ""
		_emit()
		return
	if tag == installed_tag:
		# Already running this release's patch: nothing to offer.
		state = "current"
		message = ""
		_emit()
		return
	if _version_newer(tag, APP_VERSION) == false:
		state = "idle"
		_emit()
		return
	available_tag = tag
	available_name = String(found.get("name", ""))
	available_bytes = int(found.get("size", 0))
	available_url = String(found.get("browser_download_url", ""))
	available_notes = String(d.get("name", ""))
	state = "ready"
	_emit()

func _fail(why: String) -> void:
	state = "failed"
	message = why
	progress = 0.0
	push_warning("[Updater] " + why)
	_emit()

func _emit() -> void:
	emit_signal("changed")

func _parts(tag: String) -> Array:
	var t: String = tag
	if t.begins_with("v"):
		t = t.substr(1)
	var dash: int = t.find("-")
	if dash > 0:
		t = t.substr(0, dash)
	var out: Array = []
	for piece in t.split("."):
		out.append(int(piece))
	while out.size() < 3:
		out.append(0)
	return out

# True when `tag` is a later version than `current`. Compares numbers, not text,
# so 0.10.0 counts as newer than 0.9.0.
func _version_newer(tag: String, current: String) -> bool:
	var a: Array = _parts(tag)
	var b: Array = _parts(current)
	for i in range(3):
		if int(a[i]) > int(b[i]):
			return true
		if int(a[i]) < int(b[i]):
			return false
	return false

static func human_size(bytes: int) -> String:
	if bytes >= 1048576:
		return "%.1f MB" % (float(bytes) / 1048576.0)
	if bytes >= 1024:
		return "%d KB" % int(round(float(bytes) / 1024.0))
	return "%d B" % bytes

func _read_json(path: String) -> Dictionary:
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var d = parse_json(txt)
	if d is Dictionary:
		return d
	return {}
