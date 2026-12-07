extends SceneTree

const OLD := ".import/signs.png-3ef48082126b95ea1782f9cc1d3555c9.stex"
const NEW := ".import/t_ja-asphalt-grass.png-79af518a2e62a573384a0c46e49e32b3.stex"
const AT := "res://.import/probe_tex.stex"

func _mk(pck: String, src: String) -> bool:
	var p := PCKPacker.new()
	if p.pck_start(pck) != OK:
		print("[pakt] pck_start failed ", pck)
		return false
	var abs_src: String = ProjectSettings.globalize_path("res://") + src
	if p.add_file(AT, abs_src) != OK:
		print("[pakt] add_file failed ", abs_src)
		return false
	p.flush()
	return true

func _flags() -> int:
	if not ResourceLoader.exists(AT):
		return -1
	var t: Texture = load(AT)
	if t == null:
		return -2
	return (t as StreamTexture).get_flags()

func _init() -> void:
	var a := "/tmp/pak_a.pck"
	var b := "/tmp/pak_b.pck"
	if not _mk(a, OLD) or not _mk(b, NEW):
		quit(1)
		return
	print("[pakt] A(base)=", File.new().open(a, File.READ), " B(patch)=", File.new().open(b, File.READ))
	print("[pakt] before mount flags=", _flags())
	print("[pakt] mount base A ok=", ProjectSettings.load_resource_pack(a, false), " flags=", _flags())
	print("[pakt] mount patch B replace=true ok=", ProjectSettings.load_resource_pack(b, true), " flags=", _flags())
	quit()
