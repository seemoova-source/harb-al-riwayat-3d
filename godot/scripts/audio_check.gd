extends SceneTree
func _initialize() -> void:
	var paths := ["res://assets/audio/step_sand_1.wav", "res://assets/audio/step_sand_2.wav",
		"res://assets/audio/spell_fire2.wav", "res://assets/audio/spell_frost2.wav",
		"res://assets/audio/spell_bolt2.wav", "res://assets/audio/spell_shadow.wav",
		"res://assets/audio/spell_silence.wav", "res://assets/audio/spell_song.wav",
		"res://assets/audio/spell_clock.wav", "res://assets/audio/spell_gate.wav"]
	var bad := 0
	for p in paths:
		var s = load(p)
		if s == null:
			print("AUDIO missing ", p)
			bad += 1
		else:
			print("AUDIO ok ", p.get_file(), " len=%.2f" % s.get_length(), " rate=", s.mix_rate)
	print("AUDIO total=", paths.size(), " missing=", bad)
	quit()
