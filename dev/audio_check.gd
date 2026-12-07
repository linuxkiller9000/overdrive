extends SceneTree
# Dev check: prove each audio slot loads from the imported resource and report its
# real length and loop state. Never shipped.
func _init() -> void:
	var paths: Array = [
		"res://audio/engines/engine_idle.wav",
		"res://audio/engines/engine_low.wav",
		"res://audio/engines/engine_mid.wav",
		"res://audio/engines/engine_high.wav",
		"res://audio/sfx/tire_screech.wav",
		"res://audio/music/neon_synthwave_house.ogg",
		"res://audio/music/menu_neon_pulse.wav",
	]
	for p in paths:
		var ok: bool = ResourceLoader.exists(p)
		var s = load(p) if ok else null
		if s == null:
			print("[AudioCheck] %s MISSING" % p)
			continue
		var lp: String = "?"
		if s is AudioStreamSample:
			lp = str(s.loop_mode)
		elif s is AudioStreamOGGVorbis:
			lp = str(s.loop)
		print("[AudioCheck] %s len=%.3fs loop=%s class=%s" % [p.get_file(), s.get_length(), lp, s.get_class()])
	quit()
