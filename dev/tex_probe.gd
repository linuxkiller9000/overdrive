extends SceneTree

func _init() -> void:
	for p in ["res://tracks/jarama/tex/t_ja-asphalt-grass.png", "res://tracks/jarama/tex/t_concrete.png", "res://tracks/procedural/tex/signs.png"]:
		var t: Texture = load(p)
		if t == null:
			print("[tex] MISSING ", p)
			continue
		var f: int = 0
		if t is StreamTexture:
			f = (t as StreamTexture).get_flags()
		print("[tex] ", p.get_file(), " flags=", f, " mipmaps=", (f & Texture.FLAG_MIPMAPS) != 0, " filter=", (f & Texture.FLAG_FILTER) != 0)
	quit()
