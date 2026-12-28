extends "res://scripts/dev/shop_clicks.gd"
## The story as a child would click through it, with the real mouse: does every way out of a level lead to the next one, and does every
## screen say where you are? (story.gd; the owner, 2026-12-28: "you have no idea where you left off or what is coming next")
##   godot --headless --path . -s res://scripts/dev/campaign_clicks.gd -- --profile=test_story --part=new|old|end|hunt [--size=1280x720]
## new: a new player, levels 1 to 4, every button after a level once.     old: a save from before 1.0.6, that stands on a finished level.
## end: the last level with one left out, that one, and then everything's finished.     hunt: from one monster to the next.

var Story: GDScript
var pr: Node
var st: Node


func _run() -> void:
	await process_frame
	st = root.get_node("Settings")
	pr = root.get_node("Profile")
	Story = load("res://scripts/line/story.gd")
	load("res://scripts/line/version.gd").asked = true
	if st.has_arg("size"):
		var s: PackedStringArray = st.arg("size").split("x")
		root.size = Vector2i(int(s[0]), int(s[1]))
	for k in pr.data.keys():                  # nothing left over from the last time
		if str(k).begins_with("line_"):
			pr.data.erase(k)
	pr.data.merge(pr.defaults())
	pr.data["line_kit"] = "rifleman"
	await call("_part_" + st.arg("part", "new"))
	print("STORY %s done, %d wrong" % [st.arg("part", "new"), bad])
	st.quit_game()


# ---------------------------------------------------------------- the four walks
func _part_new() -> void:
	await _open_start()
	_says("a new player", "START THE MISSION", "Level 1 of 13: Harbour at Dawn")
	await _press(_button("START THE MISSION"))
	await _in_level(1)
	await _win()
	ok("the results name the next one", _button("ON TO LEVEL 2:  ROOFTOPS") != null, _all_buttons())
	ok("and it's the button Enter presses", root.gui_get_focus_owner() == _button("ON TO LEVEL 2"), str(root.gui_get_focus_owner()))
	ok("it's saved already, whatever you press now", int(_saved().get("line_level", 0)) == 2, str(_saved().get("line_level")))
	await _press(_button("Spend your coins"))
	var room := await _room()
	var next := room.find_child("Next", true, false) as Button
	ok("the team room says what's next", next != null and next.text == "NEXT MISSION\nLevel 2: Rooftops", next.text if next else "no button")
	await _press(next)
	await _in_level(2)
	await _win()
	await _press(_button("Back to the start screen"))
	await _start_there()
	_says("back from level 2", "CONTINUE: LEVEL 3", "You've finished 2 of 13.  Next: Level 3: Avalanche Station")
	await _press(_button("QUICK BATTLE"))
	await _press(_button("9", true))
	ok("a quick battle on map 9", Story.map() == 9 and _button("START THE BATTLE") != null, _all_buttons())
	await _press(_button("THE STORY"))
	_says("after looking at a battle", "CONTINUE: LEVEL 3", "Avalanche Station")
	await _press(_button("TEAM ROOM"))
	room = await _room()
	await _press(room.find_child("Back", true, false))
	_says("in and out of the team room", "CONTINUE: LEVEL 3", "Avalanche Station")
	await _press(_button("CONTINUE: LEVEL 3"))
	await _in_level(3)
	await _win()
	await _press(_button("Play it again"))
	await _in_level(3)
	await _win()
	await _press(_button("ON TO LEVEL 4:  SAVANNA AIRFIELD"))
	await _in_level(4)
	pr.load_profile()                         # the game is closed in the middle of level 4 and opened again
	await _open_start()
	_says("the next day", "CONTINUE: LEVEL 4", "You've finished 3 of 13.  Next: Level 4")
	await _press(_button("1", true))
	_says("an old one, picked by hand", "PLAY LEVEL 1 AGAIN", "Still new for you: Level 4")


func _part_old() -> void:
	pr.data["line_best"] = {"1": 3, "2": 2, "3": 4, "4": 1, "5": 2}
	pr.data["line_done"] = 5
	pr.data["line_level"] = 5
	await _open_start()
	_says("an old save", "CONTINUE: LEVEL 6", "You've finished 5 of 13.  Next: Level 6: Canyon Road")
	await _press(_button("3", true))
	_says("level 3 again", "PLAY LEVEL 3 AGAIN", "You've finished this one: ★★★★")
	pr.save()
	pr.load_profile()
	await _open_start()
	_says("only moved on once", "PLAY LEVEL 3 AGAIN", "")
	await _press(_button("9", true))
	_says("a jump ahead", "START LEVEL 9", "Level 9")
	for q in [[{"1": 2.0, "2": 2.0, "3": 1.0, "4": 1.0, "5": 1.0, "6": 1.0, "7": 1.0, "8": 1.0, "9": 1.0, "10": 1.0, "12": 1.0, "13": 1.0}, 13, "CONTINUE: LEVEL 11", "You've finished 12 of 13.  The only one left: Level 11: The Iron Train"],
			[{}, 1, "START THE MISSION", "Level 1 of 13"]]:
		pr.data.erase("line_story")
		pr.data["line_best"] = q[0]
		pr.data["line_level"] = q[1]
		await _open_start()
		_says("%d finished" % (q[0] as Dictionary).size(), q[2], q[3])


func _part_end() -> void:
	pr.data["line_story"] = 1
	for i in range(1, 13):
		if i != 11:
			pr.data["line_best"][str(i)] = 2
	pr.data["line_done"] = 12
	pr.data["line_level"] = 13
	await _open_start()
	_says("the last one", "CONTINUE: LEVEL 13" if Story.finished(12) else "", "You've finished 11 of 13.  Next: Level 13")
	await _press(_button("CONTINUE: LEVEL 13"))
	await _in_level(13)
	await _win()
	ok("one was left out", _button("ON TO LEVEL 11:  THE IRON TRAIN") != null and _text("One mission is still waiting"), _all_buttons())
	await _press(_button("Spend your coins"))
	var room := await _room()
	await _press(room.find_child("Next", true, false))
	await _in_level(11)
	await _win()
	ok("everything is finished", _button("ON TO LEVEL") == null and _text("You've finished all 13 missions"), _all_buttons())
	await _press(_button("Back to the start screen"))
	await _start_there()
	_says("everything is finished", "PLAY LEVEL 1 AGAIN", "You've finished all 13!")
	# (the levels themselves take a while to build: only the sums)
	ok("the story again, from the start", Story.after(1, false) == 2 and Story.after(13, false) == 0)
	pr.data["line_best"] = {"1": 1, "2": 1, "4": 1, "5": 1}
	ok("level 3 was left out, and now it's done: 6 comes next", (func() -> int: pr.data["line_best"]["3"] = 1; return Story.after(3, true)).call() == 6)
	ok("level 2 again: 3 comes next", Story.after(2, false) == 3)
	ok("with friends: always the one after it", Story.after(3, true, true) == 4 and Story.after(3, false, true) == 4)


func _part_hunt() -> void:
	pr.data["line_mode"] = "hunt"
	pr.data["line_level"] = 6
	await _open_start()
	ok("a hunt", _button("START THE HUNT") != null, _all_buttons())
	await _press(_button("START THE HUNT"))
	await _in_level(0)
	ok("the first monster", current_scene.Beasts.picked() == 1)
	await _win()
	var b := _button("On to the next monster")
	ok("the next monster has a button", b != null, _all_buttons())
	await _press(_button("Spend your coins"))
	var room := await _room()
	ok("the team room goes back to the hunt", (room.find_child("Next", true, false) as Button).text.begins_with("START THE HUNT"), (room.find_child("Next", true, false) as Button).text)
	await _press(room.find_child("Back", true, false))
	await _press(_button("START THE HUNT"))
	await _in_level(0)
	await _win()
	await _press(_button("On to the next monster"))
	await _in_level(0)
	ok("the second monster", current_scene.Beasts.picked() == 2, str(current_scene.Beasts.picked()))
	ok("the story hasn't moved", Story.at() == 6, str(Story.at()))


# ---------------------------------------------------------------- hands and eyes
func _saved() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(pr.line_path()))
	return d if d is Dictionary else {}


## A button that can be seen, by how its words begin.
func _button(words: String, whole := false) -> Button:
	var last: Button = null
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and ((b as Button).text == words if whole else (b as Button).text.begins_with(words)):
			last = b
	return last


func _all_buttons() -> String:
	return str(root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text.replace("\n", " ")))


func _text(words: String) -> bool:
	return root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and words in l.text)


func _says(when: String, go: String, about: String) -> void:
	var b := _button(go)
	ok("%s: the big button says %s" % [when, go], b != null, "" if b else _all_buttons())
	if about != "":
		ok("%s: \"%s\"" % [when, about], _text(about), "" if _text(about) else str(current_scene.get("_about").text if current_scene.get("_about") else ""))
	if b:
		var r := b.get_global_rect()
		ok("%s: the button is on the screen" % when, root.get_visible_rect().encloses(r), str(r))


func _press(b: Button) -> void:
	if b == null:
		ok("a button to press", false, _all_buttons())
		return
	print("STORY click: %s" % b.text.replace("\n", " "))
	var at := b.get_global_rect().get_center()
	ok("nothing lies on top of it", top(root, at) == b, str(top(root, at)))
	await click(b)
	await frames(8)


func _open_start() -> void:
	change_scene_to_file("res://scenes/line_start.tscn")
	await _start_there()


func _start_there() -> void:
	for i in 600:
		await frames(2)
		if current_scene and current_scene.scene_file_path.ends_with("line_start.tscn") and current_scene.get("_go") != null:
			break
	await frames(20)


func _room() -> Node:
	for i in 600:
		await frames(2)
		if _find_room(root):
			break
	await frames(40)
	return _find_room(root)


## Until you can play; n = which level it must be (0 = any).
func _in_level(n: int) -> void:
	var g: Node = null
	for i in 6000:
		await process_frame
		g = current_scene
		if g == null or not g.scene_file_path.ends_with("line.tscn") or g.has_meta("seen") or not is_instance_valid(g.get("mission")) or g.get("me") == null:
			continue
		if g.mission.has_method("skip"):
			g.mission.skip()
		if g.get("playing"):
			break
	ok("a new level has begun", g != null and not g.has_meta("seen") and g.get("playing") == true)
	g.set_meta("seen", true)
	await frames(40)
	if n > 0:
		ok("it's level %d" % n, int(g.level_info["n"]) == n and not g.mission.get("quick"), str(g.level_info["n"]))


## The level is won; Space through the goodbye, the wall map and the names.
func _win() -> void:
	var g: Node = current_scene
	g.mission.call("_finish" if g.mission.has_method("_finish") else "_won")
	for i in 3000:
		await frames(3)
		if _button("Play it again"):
			break
		if i % 20 == 10:
			for down in [true, false]:
				var e := InputEventKey.new()
				e.keycode = KEY_SPACE
				e.physical_keycode = KEY_SPACE
				e.pressed = down
				Input.parse_input_event(e)
				await frames(2)
	ok("the results are there", _button("Play it again") != null)
	await frames(20)
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and not root.get_visible_rect().encloses((b as Button).get_global_rect()):
			ok("on the screen: %s" % (b as Button).text, false, str((b as Button).get_global_rect()))
