extends SceneTree
## PLAY TOGETHER with the real mouse and the real keys, two copies at real speed, exactly as two children on two computers would do it: the question
## FAMILY or REALISTIC, PLAY TOGETHER, HOST A GAME / JOIN, choosing a soldier and a level, START, walking and shooting, the next level, and home again.
## (wire_check.sh starts games with flags: it would never notice a button that can't be reached or doesn't do anything.)
##   scripts/dev/wifi_clicks.sh            both copies, about a minute and a half, and what each of them says

var bad := 0
var n := 0
var host := false
var who := ""
var net: Node
var t0 := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, yes: bool, more := "") -> bool:
	n += 1
	if not yes:
		bad += 1
	print("%s %s: %s %s  [%.0f s]" % ["PASS" if yes else "FAIL", who, what, more, (Time.get_ticks_msec() - t0) / 1000.0])
	return yes


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


## Wait until something is so (at most s seconds).
func until(f: Callable, s := 20.0) -> bool:
	var e := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < e:
		if f.call():
			return true
		await process_frame
	return false


## What lies on top at a point of the window (the last one drawn that wants the mouse).
func top(at_node: Node, at: Vector2) -> Control:
	var best: Control = null
	for c in at_node.get_children(true):
		if c is CanvasItem and not (c as CanvasItem).is_visible_in_tree() or c is CanvasLayer and not (c as CanvasLayer).visible:
			continue
		var x := top(c, at)
		if x:
			best = x
	if best == null and at_node is Control and (at_node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and (at_node as Control).get_global_rect().has_point(at):
		best = at_node
	return best


func find(text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):          # exactly that one first ("1" is not "10")
		if (b as Button).is_visible_in_tree() and not b.is_queued_for_deletion() and ((b as Button).text == text or str(b.name) == text):
			return b
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and not b.is_queued_for_deletion() and (b as Button).text.to_upper().begins_with(text.to_upper()):
			return b
	return null


## The mouse goes there and presses. The button must be on the screen, whole, with nothing on top of it.
func click(text: String, s := 15.0) -> bool:
	if not await until(func() -> bool: return find(text) != null, s):
		return ok("there's a button %s" % text, false, str(root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text).slice(0, 14)))
	await wait(0.35)
	var b := find(text)
	if b == null:
		return ok("the button %s stays" % text, false)
	var r := b.get_global_rect()
	var seen := root.get_visible_rect()
	var over := top(root, r.get_center())
	var good := ok("\"%s\" can be reached" % b.text.replace("\n", ", "), seen.encloses(r) and over == b and not b.disabled, "" if seen.encloses(r) and over == b else "at %s of %s, on top: %s%s" % [r, seen.size, over, ", grey" if b.disabled else ""])
	await _press(b)
	return good


func _press(b: Control) -> void:
	var at := b.get_global_transform_with_canvas() * (b.size * 0.5)
	at = root.get_final_transform() * at if root.content_scale_mode != Window.CONTENT_SCALE_MODE_DISABLED else at
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	await process_frame
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await process_frame
		await process_frame


func key(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func tap(action: String) -> void:
	key(action, true)
	await wait(0.08)
	key(action, false)
	await wait(0.08)


func playing() -> bool:
	return current_scene != null and current_scene.get("me") != null and is_instance_valid(current_scene.me) and current_scene.playing and current_scene.wire != null and current_scene.wire.started


func _room() -> Node:
	for c in current_scene.hud.get_children():
		if c.get_script() and str(c.get_script().resource_path).ends_with("team_room.gd"):
			return c
	return null


func friend() -> Node:
	var l: Array = current_scene.people().filter(func(u): return u != current_scene.me)
	return l[0] if not l.is_empty() else null


func _run() -> void:
	await process_frame
	t0 = Time.get_ticks_msec()
	var st: Node = root.get_node("Settings")
	var pr: Node = root.get_node("Profile")
	net = root.get_node("Net")
	host = st.has_arg("role-host")
	who = "host" if host else "friend"
	if st.has_arg("size"):
		var s: PackedStringArray = st.arg("size").split("x")
		root.size = Vector2i(int(s[0]), int(s[1]))
	pr.data["line_sign"] = "Hosty" if host else "Joiny"
	pr.data["line_done"] = 13
	pr.data["line_best"] = {}
	for k in ["line_mode", "line_hunt", "line_level", "line_difficulty"]:          # (left over from the last time this test ran)
		pr.data[k] = {"line_mode": "story", "line_hunt": 1, "line_level": 1, "line_difficulty": "easy"}[k]
	pr.data["line_kit"] = "rifleman"
	pr.data["line_cash"] = 9000
	pr.data.erase("line_arms")
	load("res://scripts/line/arms.gd").buy("mg" if host else "sniper", "x3" if host else "x10")
	st.line_wifi = false                     # the very first time on this computer
	change_scene_to_file("res://scenes/line_start.tscn")
	await wait(1.0)
	await click("Pick_REALISTIC" if host else "Pick_FAMILY")
	await wait(0.6)
	if not host:
		await wait(4.0)                      # (the host is a bit quicker)
	if not host and st.has_arg("typed"):     # it doesn't show up by itself: the number that's on the host's screen, typed
		await click("PLAY TOGETHER" if find("PLAY TOGETHER") else "JOIN HOSTY")
		await wait(1.0)
		if net.is_online():
			net.leave(false)
			await wait(1.0)
		var a: Array = net.local_addresses()
		var field: LineEdit = null
		for e in root.find_children("*", "LineEdit", true, false):
			if e.is_visible_in_tree() and "192" in e.placeholder_text:
				field = e
		ok("there's a place for the number", field != null and not a.is_empty() and root.get_visible_rect().encloses(field.get_global_rect()))
		await _press(field)
		for ch in str(a[0]):
			for down in [true, false]:
				var k := InputEventKey.new()
				k.unicode = ch.unicode_at(0) if down else 0
				k.keycode = OS.find_keycode_from_string("Period" if ch == "." else ch)
				k.pressed = down
				Input.parse_input_event(k)
				await process_frame
		ok("the number is in it", field.text == str(a[0]), "%d signs" % field.text.length())
		await click("Join that one")
		await _lobby_friend()
		await _play()
		return
	if not host and find("JOIN HOSTY"):      # the button on the start screen is green already: it joins at once
		await click("JOIN HOSTY")
		await _lobby_friend()
		await _play()
		return
	await click("PLAY TOGETHER")
	if host:
		await wait(1.0)
		await click("HOST A GAME")
		await _lobby_host()
	else:
		ok("the game on the Wi-Fi shows up by itself", await until(func() -> bool: return find("JOIN HOSTY") != null, 25.0))
		await click("JOIN HOSTY")
		await _lobby_friend()
	await _play()


func _play() -> void:
	var st: Node = root.get_node("Settings")
	await _fight(1, st.arg("way", "on") != "on")
	await _next_level()
	await _fight(2)
	await _home()
	print("WIFICLICKS %s: %d checks, %d failed" % [who, n, bad])
	st.quit_game(0 if bad == 0 else 1)


func _lobby_host() -> void:
	ok("the lobby is open", await until(func() -> bool: return find("Start") != null))
	await click("Pick_heavy")
	ok("you're the heavy gunner", await until(func() -> bool: return str(net.players[1].get("kit", "")) == "heavy", 3.0), str(net.players))
	# every button of the lobby does something
	for q in [["Hunt a monster", "fight", "hunt"], ["Riverlong", "hunt", null], ["Capture the flag", "fight", "flags"], ["Beat their army", "fight", "force"], ["Normal", "difficulty", "normal"], ["5", "level", 5], ["Easy", "difficulty", "easy"], ["The story", "fight", "story"], ["1", "level", 1]]:
		var was = net.lobby_cfg.get(q[1])
		await click(q[0])
		ok("%s is chosen" % q[0], net.lobby_cfg.get(q[1]) == q[2] if q[2] != null else net.lobby_cfg.get(q[1]) != was, "%s = %s" % [q[1], net.lobby_cfg.get(q[1])])
	ok("your friend comes in", await until(func() -> bool: return net.players.size() == 2, 40.0))
	ok("and takes the sniper", await until(func() -> bool: return net.players.values().any(func(p): return p.get("kit", "") == "sniper"), 15.0), str(net.players.values().map(func(p): return [p["name"], p.get("kit", "")])))
	await wait(1.5)
	await click("Start")


func _lobby_friend() -> void:
	ok("you're in", await until(func() -> bool: return find("Pick_sniper") != null and net.players.size() == 2))
	ok("the host's soldier is taken", await until(func() -> bool: return find("Pick_heavy") != null and find("Pick_heavy").disabled and "Hosty" in find("Pick_heavy").text, 15.0))
	await click("Pick_sniper")
	ok("you're the sniper", await until(func() -> bool: return str(net.players.get(net.my_id(), {}).get("kit", "")) == "sniper", 3.0))


## Walking, looking, shooting: and the other one sees it.
func _fight(level: int, short := false) -> void:
	var from_ := Time.get_ticks_msec()
	await until(func() -> bool: return current_scene != null and current_scene.get("wire") != null and current_scene.get("me") != null and int(current_scene.level_info["n"]) == level, 60.0)
	var there := Time.get_ticks_msec()
	await until(func() -> bool: return current_scene != null and current_scene.get("wire") != null and current_scene.wire.started, 60.0)
	var both := Time.get_ticks_msec()
	ok("level %d: nobody waits long" % level, both - from_ < 30000, "%.1f s to build it, %.1f s for the other one" % [(there - from_) / 1000.0, (both - there) / 1000.0])
	if level == 1 and host and not current_scene.playing:
		await wait(2.0)
		await tap("up")                      # Space: the ride
	if not ok("level %d starts" % level, await until(func() -> bool: return playing() and int(current_scene.level_info["n"]) == level, 60.0)):
		return
	var g := current_scene
	var kit := "heavy" if host else "sniper"
	ok("level %d: you're who you chose" % level, g.me.kit_id == kit, g.me.kit_id)
	ok("level %d: your sight is on your gun" % level, ("x3" if host else "x10") in g.view.name_ and (level == 1 or host or "suppressor" in g.view.name_), g.view.name_)
	ok("level %d: your friend is there" % level, await until(func() -> bool: return friend() != null, 10.0))
	if short:
		return
	if level > 1:                            # (it starts with a long flight: only who is there, and with what)
		await wait(3.0)
		ok("level %d: your friend's soldier has the right gun" % level, friend() != null and str(friend().guns[0]["id"]) == ("sniper" if host else "mg"), str(friend().guns.map(func(q): return q["id"])) if friend() else "")
		return
	await wait(3.0)
	if g.mission.step == 0 and host:
		await tap("up")                      # the ride
	ok("level %d: off the boat" % level, await until(func() -> bool: return g.mission.step > 0 and g.me.riding == null, 90.0), "step %d" % g.mission.step)
	g.me.hp = g.me.max_hp
	await wait(1.0)
	var f: Node = friend()
	if f == null:
		ok("level %d: your friend is still there" % level, false)
		return
	# in turns: first the host walks, then the friend
	var mine: Vector3 = g.me.global_position
	var his: Vector3 = f.global_position
	for turn in [true, false]:
		if turn == host:
			var from: Vector3 = g.me.global_position
			for a in ["forward", "right", "back", "left"]:
				key(a, true)
				await wait(0.7)
				key(a, false)
				if g.me.global_position.distance_to(from) > 1.5:
					break
			ok("level %d: you can walk" % level, g.me.global_position.distance_to(from) > 1.0, "%.1f m" % g.me.global_position.distance_to(from))
			var ammo := int(g.me.gun()["ammo"])
			key("fire", true)
			await wait(0.5)
			key("fire", false)
			ok("level %d: you can shoot" % level, int(g.me.gun()["ammo"]) < ammo, "%d, then %d" % [ammo, int(g.me.gun()["ammo"])])
			await wait(3.0)
		else:
			ok("level %d: you see the other one walk" % level, await until(func() -> bool: return is_instance_valid(f) and f.global_position.distance_to(his) > 0.8, 12.0), "%.1f m" % f.global_position.distance_to(his))
			await wait(3.0)
	await wait(2.0)


## The level is won: the page with the numbers, and everybody on to the next.
func _next_level() -> void:
	var g := current_scene
	if host:
		await wait(3.0)
		g.mission._finish()
	ok("the level is over for both", await until(func() -> bool: return g.mission.done, 30.0))
	# Space goes on from the goodbye and from the wall with the story
	for i in 60:
		if g.hud._end != null and is_instance_valid(g.hud._end):
			break
		await tap("up")
		await wait(1.0)
	ok("the page with the numbers", g.hud._end != null and is_instance_valid(g.hud._end))
	await wait(1.0)
	var way := str(root.get_node("Settings").arg("way", "on"))
	if host:
		await wait(8.0)
		if way == "room":                    # through the team room, and straight on from there
			await click("Spend your coins in the team room")
			await wait(0.6)
			ok("the team room says what's next", find("Next") != null and "Level 2: Rooftops" in find("Next").text, find("Next").text if find("Next") else "no button")
			await click("Next")
			return
		if way == "lobby":                   # back to the lobby: it stands on the next one
			await click("Everybody back to the lobby")
			ok("the lobby again", await until(func() -> bool: return find("Start") != null, 25.0))
			ok("on level 2 now", int(net.lobby_cfg["level"]) == 2 and find("Start").text == "START LEVEL 2", "%s, %s" % [str(net.lobby_cfg), find("Start").text if find("Start") else ""])
			await click("Beat their army")
			await click("9")
			ok("a battle on map 9", int(net.lobby_cfg["level"]) == 9 and net.lobby_cfg["fight"] == "force", str(net.lobby_cfg))
			await click("The story")
			ok("and the story is still on level 2", int(net.lobby_cfg["level"]) == 2, str(net.lobby_cfg))
			await wait(9.0)
			await click("Start")
			return
		await click("Everybody on to")
		return
	ok("the friend knows what's next", root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and "Next:  Level 2, Rooftops" in l.text))
	ok("the friend's own story has moved on, too", int(root.get_node("Profile").data["line_level"]) == 2)
	# the friend buys something while the host waits: it's on the gun in the next level
	await click("Spend your coins in the team room")
	await wait(0.6)
	await click("Tab_arms")
	ok("the shop shows the gun of the soldier you are", _room() != null and _room()._gun == "sniper", str(_room()._gun) if _room() else "")
	await click("Part_suppressor")
	await wait(0.4)
	ok("bought between two levels", load("res://scripts/line/arms.gd").owns("sniper", "suppressor"))
	await click("Back")


## Esc, and out.
func _home() -> void:
	if not host:
		await wait(1.0)
		await tap("menu")
		ok("Esc opens the menu", await until(func() -> bool: return find("Go on") != null, 5.0))
		await click("Leave the game")
		await click("Sure")
		ok("the start screen again", await until(func() -> bool: return not net.is_online() and current_scene != null and find("OK") != null or find("PLAY TOGETHER") != null or find("JOIN HOSTY") != null, 20.0))
		await wait(2.0)
		return
	ok("the friend has gone, you play on", await until(func() -> bool: return friend() == null, 40.0) and playing())
	await wait(2.0)
	await tap("menu")
	ok("Esc opens the menu", await until(func() -> bool: return find("Go on") != null, 5.0))
	for w in ["Everybody back", "Stop"]:
		if find(w):
			await click(find(w).text)
			if find("Sure"):
				await click("Sure")
			break
	ok("the lobby or the start screen", await until(func() -> bool: return find("Start") != null or find("PLAY TOGETHER") != null, 20.0))
	await wait(1.0)
