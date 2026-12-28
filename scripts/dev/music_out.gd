extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var S: GDScript = load("res://scripts/audio/synth.gd")
	var M: GDScript = load("res://scripts/audio/music.gd")
	var sfx: Node = root.get_node("Sfx")
	for key in M.KEYS:
		var b: PackedFloat32Array = sfx.raw_music(key)
		S.to_wav(b, M.RATE).save_to_wav(OS.get_cmdline_user_args()[0] + "/" + str(key).replace("/", "_") + ".wav")
		print("%s %.3f s peak %.2f" % [key, b.size() / float(M.RATE), S.peak(b)])
	print(M.STEM_DB)
	root.get_node("Settings").quit_game()
