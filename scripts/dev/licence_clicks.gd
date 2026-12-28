extends SceneTree
## LICENCES on the start screen, with the real mouse: does the page open, say what it must, change pages, and close again (BACK and Esc)?
##   godot --headless --path . -s res://scripts/dev/licence_clicks.gd -- --profile=test [--looks=<folder> (needs a window)]
var bad := 0
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func click(b: Control) -> void:
	var p := b.get_global_rect().get_center() * (Vector2(root.size) / root.get_visible_rect().size)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await frames(3)


func button(over: Node, word: String) -> Button:
	for b in over.find_children("*", "Button", true, false):
		if (b as Button).text == word:
			return b
	return null


func snap(n: String) -> void:
	await frames(6)
	if out != "":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92)


func _run() -> void:
	await process_frame
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	(load("res://scripts/line/version.gd") as GDScript).asked = true
	change_scene_to_file("res://scenes/line_start.tscn")
	await frames(14)
	var s: Node = current_scene
	var b := button(s, "Licences")
	ok("there's a button", b != null and b.is_visible_in_tree())
	var on: bool = root.get_visible_rect().encloses(b.get_global_rect())
	ok("all of it is on the screen", on, str(b.get_global_rect()))
	ok("so is Quit", root.get_visible_rect().encloses(button(s, "Quit").get_global_rect()))
	await snap("start")
	await click(b)
	ok("a click opens the page", s.has_node("Licences"))
	var t: RichTextLabel = s.find_child("Text", true, false)
	ok("first: this game, MIT", t.text.contains("MIT License") and t.text.contains("HOLD THE LINE"))
	await snap("ours")
	await click(button(s.get_node("Licences"), "The sounds"))
	ok("the sounds", t.text.contains("rubberduck") and t.text.contains("CC0") and not t.text.contains("](") and not t.text.contains("|"))
	await snap("sounds")
	await click(button(s.get_node("Licences"), "Godot Engine"))
	ok("Godot's own text", t.text.contains("Juan Linietsky") and t.text.contains("Permission is hereby granted") and t.text.contains("FreeType") and t.text.length() > 50000, "%d letters" % t.text.length())
	await snap("godot")
	await click(button(s.get_node("Licences"), "BACK"))
	ok("BACK closes it", not s.has_node("Licences"))
	await click(b)
	ok("and it opens again", s.has_node("Licences"))
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)
	ok("Esc closes it too", not s.has_node("Licences"))
	print("LICENCES %d failed" % bad)
	st.quit_game(1 if bad > 0 else 0)
