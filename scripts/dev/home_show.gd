extends SceneTree
## Level 13, the very end: on the helicopter, off the island, and what's left of the fortress. Pictures, and does it run to its end?
##   -s res://scripts/dev/home_show.gd -- --line-hands --profile=test_home --line-level=13 --line-step=6 [--looks=<folder>] [--every=1.0] [--skip: Space after 9 s] [--cut=6: begin with that picture, --until=9: and end before that one]
## (a window that never takes anybody's keys)
var g: Node
var m: Node
var out := ""
var bad := 0


func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.position = Vector2i(-6000, 200)
	_run.call_deferred()


## macOS doesn't draw a window nobody can see: then smoke and fire, which live on the graphics card, stand still. So it's drawn by hand, every frame.
var _ms := PackedFloat32Array()
var _dts := PackedFloat32Array()
func _process(dt: float) -> bool:
	if g != null and is_instance_valid(g) and is_instance_valid(g.get("mission")) and g.mission.get("farewell") != null:
		_dts.append(dt * 1000.0)
	if out != "" and g != null and is_instance_valid(g) and g.get("mission") != null and is_instance_valid(g.mission) and g.mission.get("farewell") != null and not DisplayServer.window_can_draw():
		var t := Time.get_ticks_usec()
		RenderingServer.force_draw(false, dt)
		_ms.append((Time.get_ticks_usec() - t) / 1000.0)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return false


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func snap(n: String) -> void:
	if out == "":
		return
	await process_frame
	RenderingServer.force_draw(false, 0.0)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)


func _run() -> void:
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	var every := float(st.arg("every", "1.0"))
	change_scene_to_file("res://scenes/line.tscn")
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	m = g.mission
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	g.me.global_position = m._by(m._spot("pad"))
	g.level.mountain(true)
	g.level.dawn(1.0, 0.05)
	m._film_secs = 0.0
	m._phase = 5
	m._t = 1.0
	for i in 400:
		for u in g.foes():
			g.fighters.erase(u)
			u.queue_free()
		await physics_frame
		if m._bird and m._bird.mode == "hover":
			break
	ok("the helicopter is there", is_instance_valid(m._bird))
	m.board_all(m._bird)
	m._home_only = true               # (no goodbye on the pad: that's finale_show.gd)
	m._away()
	var t0: float = g.clock
	var n := 0
	var ruin := 0
	var skip: bool = st.has_arg("skip")
	var pressed := false
	var over := func() -> bool: return m.done and m.farewell == null          # (the scene itself says "done" so that the game's display is off)
	var first := int(st.arg("cut", "0"))
	var last := int(st.arg("until", "99"))
	if first > 0:                     # only these pictures: everything before them has already happened
		var f: Node = m.farewell
		f._ran = f.RUNS.size()
		f._clock = 0.0
		for i in first:
			f._clock += float(f.SHOTS[i])
		if f._clock > 30.0:
			g.level.ruin_the_rest()
		f._cut = first - 1
		f._next()
	while not over.call() and g.clock - t0 < 150.0 and (not is_instance_valid(m.farewell) or m.farewell._cut < last):
		var to: float = t0 + n * every
		while g.clock < to and not over.call():
			await physics_frame
			if skip and not pressed and g.clock - t0 > 9.0:          # somebody has seen enough: the real key
				pressed = true
				for down: bool in [true, false]:
					var k := InputEventKey.new()
					k.keycode = KEY_SPACE
					k.physical_keycode = KEY_SPACE
					k.pressed = down
					Input.parse_input_event(k)
		ruin = maxi(ruin, g.level._ruined.size())
		await snap("%02d" % n)
		if out != "" and n % 4 == 0 and is_instance_valid(m.farewell) and m.farewell.get("_smoke"):
			print("HOME %02d %d fps, bombs %s, smoke %s" % [n, Engine.get_frames_per_second(), g.fx.stats(), m.farewell._smoke.stats()])
		n += 1
	var secs: float = g.clock - t0
	if first > 0 or last < 99:
		print("HOME CHECK pictures %d to %d, %d wrong" % [first, last, bad])
		st.quit_game()
		return
	if skip:
		ok("Space ends it, and the level too", over.call() and secs < 12.0, "after %.1f s" % secs)
		ok("and the game's own effects are back to one", g.level.ruin_fx == null)
	else:
		ok("and the level ends", over.call() and secs > 90.0 and secs < 125.0, "after %.1f s" % secs)
		ok("every building is down", ruin == g.level._houses.size(), "%d of %d" % [ruin, g.level._houses.size()])
	if _ms.size() > 10:
		var q := _ms.duplicate()
		q.sort()
		print("HOME drawn %d times, a picture took %.1f ms in the middle, %.1f at the slow end (95%%)" % [q.size(), q[q.size() / 2], q[int(q.size() * 0.95)]])
	_dts.sort()
	print("HOME %d frames, %.1f ms in the middle, %.1f at the slow end (95%%), %.1f the slowest" % [_dts.size(), _dts[_dts.size() / 2], _dts[int(_dts.size() * 0.95)], _dts[_dts.size() - 1]])
	print("HOME CHECK done, %d wrong" % bad)
	st.quit_game()
