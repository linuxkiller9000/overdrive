extends SceneTree

func _init() -> void:
	for p in ["res://tracks/braga/tex/t_pc-tree1_n.png", "res://tracks/braga/tex/t_pc-treeg1_n.png"]:
		var t: Texture = load(p)
		if t == null:
			print("[tex] MISSING ", p)
			continue
		var f: int = (t as StreamTexture).get_flags()
		print("[tex] ", p.get_file(), " flags=", f, " mipmaps=", (f & Texture.FLAG_MIPMAPS) != 0)
	quit()
