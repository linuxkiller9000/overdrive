extends SceneTree

# End-to-end: the .stex this texture needs has been moved off disk, so the only
# place it can come from is the patch pak. If it loads and reports mipmaps, the
# pak really does carry usable texture data at the path the .import remap asks for.
const PAK := "build/patch/overdrive-patch-2ff97f4.pck"
const TEX := "res://tracks/jarama/tex/t_ja-asphalt-grass.png"

func _init() -> void:
	print("[mount] exists before=", ResourceLoader.exists(TEX))
	print("[mount] mount ok=", ProjectSettings.load_resource_pack(PAK, true))
	var t: Texture = load(TEX)
	if t == null:
		print("[mount] LOAD FAILED")
		quit(1)
		return
	var flags: int = (t as StreamTexture).get_flags()
	print("[mount] loaded ", t.get_width(), "x", t.get_height(), " flags=", flags,
		" mipmaps=", (flags & Texture.FLAG_MIPMAPS) != 0)
	quit()
