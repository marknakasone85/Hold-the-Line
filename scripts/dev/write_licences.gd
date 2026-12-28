extends SceneTree
## tools/build_all.sh: godot --headless --path . -s res://scripts/dev/write_licences.gd -- --profile=test <folder>
## writes GODOT_COPYRIGHT.txt and SOUND_CREDITS.txt there (what Godot's licence asks us to give people together with the game).

func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var L: GDScript = load("res://scripts/line/licences.gd")
	for q in [["GODOT_COPYRIGHT.txt", L.godot()], ["SOUND_CREDITS.txt", L.sounds()]]:
		var f := FileAccess.open(a[a.size() - 1].path_join(q[0]), FileAccess.WRITE)
		f.store_string(q[1])
		f.close()
	root.get_node("Settings").quit_game()
