extends SceneTree
func _initialize() -> void:
	for p in ["res://assets/audio/step_sand_1.wav", "res://assets/audio/step_sand_2.wav"]:
		var s = load(p)
		if s == null:
			print("AUDIO missing ", p)
		else:
			print("AUDIO ok ", p, " len=", s.get_length(), " rate=", s.mix_rate)
	quit()
