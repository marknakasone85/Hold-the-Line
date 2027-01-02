extends SceneTree
## Level 13, the last half minute before the jets (rally.gd): your team goes down, B and the kangaroo, F and Flash, the quokkas' grenades, the gorillas,
## the jets, and the dog. With the real keys, as somebody would play it. --idle: nobody presses anything, and it must go on all the same.
##   -s res://scripts/dev/rally_check.gd -- --line-hands --profile=test_rally --line-level=13 --line-step=6 [--looks=<folder>] [--difficulty=] [--idle]
## (a window that never takes anybody's keys; it's drawn by hand when macOS doesn't)
var g: Node
var m: Node
var out := ""
var bad := 0
var _began := 0.0
var _dts := PackedFloat32Array()


func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.position = Vector2i(-6000, 200)
	_run.call_deferred()


func _process(dt: float) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if out != "" and m != null and is_instance_valid(m):
		_dts.append(dt * 1000.0)
		if not DisplayServer.window_can_draw():
			RenderingServer.force_draw(false, dt)
	return false


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s   %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func secs(s: float) -> void:
	var t: float = g.clock + s
	while g.clock < t:
		await physics_frame


func until(what: Callable, most: float) -> bool:
	var t: float = g.clock + most
	while g.clock < t:
		if what.call():
			return true
		await physics_frame
	return what.call()


func snap(n: String) -> void:
	if out == "":
		return
	await process_frame
	RenderingServer.force_draw(false, 0.0)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)
	var q = m.rally._gun
	if is_instance_valid(q):
		print("RALLY gun at %s: %s turned %s, seen %s, %.2f m from his middle, aim %s" % [n, q.global_position.snappedf(0.01), q.rotation.snappedf(0.01), q.is_visible_in_tree(), q.position.length(), m.rally._aim_at.snappedf(0.1)])


func key(k: Key, held := 0.06) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		if down:
			await secs(held)


func face(p: Vector3) -> void:
	var d: Vector3 = p - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)


func put(p: Vector3) -> void:
	g.me.global_position = p + Vector3(0, 0.1, 0)
	g.me.velocity = Vector3.ZERO


func _run() -> void:
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	var idle: bool = st.has_arg("idle")
	change_scene_to_file("res://scenes/line.tscn")
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	m = g.mission
	var r: Node = m.rally
	put(m._by(m._spot("pad")))
	g.safe_until[g.me.uid] = g.clock + 30.0
	await until(func() -> bool:
		for u in g.foes():
			g.fighters.erase(u)
			u.queue_free()
		return m._phase >= 3, 60.0)
	await until(func() -> bool: return not m.film(), 15.0)
	await secs(2.0)
	m._fight_t = float(m._army_of()["secs"]) - 18.5
	var h: Node = m._horde
	# ---- 1: your team goes down, and you don't
	ok("it begins", await until(func() -> bool: return r.stage == r.HIT, 5.0))
	g.safe_until[g.me.uid] = 0.0
	_began = g.clock
	put(g.level.near(r._top(r._k)[0] + r._top(r._k)[1] * 7.0))
	ok("everybody of yours is down", await until(func() -> bool: return g.squad().size() == 4 and g.squad().all(func(u): return u.downed), 5.0), "%d of %d" % [g.squad().filter(func(u): return u.downed).size(), g.squad().size()])
	await secs(0.5)
	ok("you're told to find cover", m.title == "FIND COVER!" and m.aim != Vector3.INF, "%s, %.0f m" % [m.title, m.aim.distance_to(g.me.global_position)])
	face(m.aim)
	await secs(0.2)
	await snap("a_down")
	var f0: Node = g.squad()[0]
	var was: Vector3 = g.me.global_position
	put(f0.global_position + Vector3(0.9, 0, 0))
	await secs(0.3)
	ok("you can't get them up yourself", g.use_now.get("id", "") != "help", str(g.use_now.get("id", "")))
	put(was)
	if not idle:
		put(r._cover)
	# ---- 2: B
	ok("then B", await until(func() -> bool: return r.stage == r.BOMB, 12.0), m.title)
	face(r._roo + Vector3(0, 1.0, 0))
	await secs(1.2)
	await snap("b_press")
	var before: int = h.stopped
	var t0: float = g.clock
	if not idle:
		await key(KEY_B)
	ok("the kangaroo kicks", await until(func() -> bool: return r._kick_t >= 0.0, 16.0 if idle else 0.5))
	t0 = g.clock
	var leant := false
	while m.film() and g.clock - t0 < 14.0:
		await secs(0.35)
		leant = leant or float(r._friend("matilda")["node"].get_meta("an")["prop"]) > 0.8
		await snap("c_kick_%03d" % int((g.clock - t0) * 10.0))
	ok("back on her tail first", leant)
	ok("and you have the game back after it", not m.film(), "%.1f s" % (g.clock - t0))
	ok("a direct hit", h.stopped - before > 20, "%d at once" % (h.stopped - before))
	# ---- 3: get to Flash
	ok("GET TO FLASH", await until(func() -> bool: return r.stage == r.FLASH, 3.0) and m.title == "GET TO FLASH!" and m.aim.distance_to(g.me.global_position) > 4.0, "%.0f m away" % m.aim.distance_to(g.me.global_position))
	face(m.aim)
	await secs(0.4)
	await snap("d_get_to_flash")
	if not idle:
		await key(KEY_F)
		await secs(0.3)
		ok("F from far away does nothing", r.stage == r.FLASH and not g.lent)
		put(g.level.near(r._friend("flash")["node"].global_position + r._top(r._k)[1] * 2.2))
		face(m.aim)
		await secs(0.9)
		ok("the screen says what F does", m.f_hint() == "F: give Flash your gun", m.f_hint())
		await snap("e_flash_waits")
		await key(KEY_F)
	ok("he takes your gun", await until(func() -> bool: return r.stage == r.THROW, 22.0 if idle else 1.0) and g.lent and is_instance_valid(r._gun))
	t0 = g.clock
	while m.film() and g.clock - t0 < 16.0:
		await secs(0.45)
		await snap("f_film_%03d" % int((g.clock - t0) * 10.0))
	ok("five to ten seconds of Flash shooting", not m.film() and g.clock - t0 > 5.0 and g.clock - t0 < 11.0, "%.1f s, he stopped %d" % [g.clock - t0, r.flash_got])
	put(g.level.near(r._top(r._k)[0] + r._top(r._k)[1] * 5.0))
	await secs(1.3)
	ok("you have your pistol", str(g.me.gun()["id"]) in g.PISTOLS, str(g.me.gun()["id"]))
	if not idle:
		await key(KEY_2)
		await secs(0.8)
		ok("key 2 can't get it back", str(g.me.gun()["id"]) in g.PISTOLS and g.lent)
		# ---- 4: the pistol, and grenades till they're gone, three times
		var ammo: int = g.me.gun()["ammo"]
		for i in 5:
			var p: Vector3 = h.someone_for(g.me.eye(), 60.0)
			if p != Vector3.INF:
				face(p)
			g.me.ctl["fire"] = true
			var e := InputEventAction.new()
			e.action = "fire"
			e.pressed = true
			Input.parse_input_event(e)
			await secs(0.1)
			e = e.duplicate()
			e.pressed = false
			Input.parse_input_event(e)
			await secs(0.15)
		ok("it shoots", int(g.me.gun()["ammo"]) < ammo, "%d of %d left" % [g.me.gun()["ammo"], ammo])
	await snap("g_pistol")
	before = h.stopped
	var got: int = r.quokkas.given
	var n := 0
	t0 = g.clock
	var apes_t := 0.0
	var lobs := 0
	var turned := 0.0
	var fl: Node3D = r._friend("flash")["node"]
	while r.stage == r.THROW and g.clock - t0 < 70.0:
		if m.film():
			apes_t += 0.45
			lobs = int(m.troop.apes[0]["st"].get("lob", 0))
			await secs(0.45)
			await snap("h_apes_%03d" % int((g.clock - t0) * 10.0))
			continue
		turned = maxf(turned, rad_to_deg((-fl.global_basis.z).angle_to(r._front())))
		if not idle and g.me.grenades > 0 and not m.film():
			face(r._crowd(r._k, 2.0) + Vector3(0, 4.5, 0))
			await key(KEY_G)
			n += 1
		await secs(0.55)
		if n % 4 == 1 or n < 3:
			await snap("h_grenades_%03d" % int((g.clock - t0) * 10.0))
	print("RALLY grenades: %d thrown by hand, %d have gone off, %d deliveries, %.0f s; %d fell meanwhile; Flash alone: %d" % [n, r.thrown, r.quokkas.given - got, g.clock - t0, h.stopped - before, r.flash_got])
	if not idle:
		ok("three refills", r.quokkas.given - got >= 3, "%d" % (r.quokkas.given - got))
		ok("and all of them thrown", r.thrown >= 12, "%d" % r.thrown)
	ok("Flash stops a lot of them", r.flash_got > 12, str(r.flash_got))
	ok("and keeps his eyes on his road", turned < 65.0, "at most %.0f degrees off" % turned)
	ok("the gorillas throw, too", m.troop.apes.filter(func(a): return int(a["st"]["throw"]) > 2).size() >= 4, str(m.troop.apes.map(func(a): return a["st"]["throw"])))
	ok("the silverback got one from a quokka and threw it", lobs == 1 and apes_t > 8.0, "%d, %.0f s of gorillas" % [lobs, apes_t])
	ok("you're still on your feet", g.me.active(), "hp %.0f" % g.me.hp)
	# ---- 5: the jets, and the dog
	ok("then they're over you", await until(func() -> bool: return m._phase == 4, 3.0))
	await secs(2.0)
	await snap("i_overrun")
	ok("and the jets come", await until(func() -> bool: return m._phase == 5, 10.0), "%.0f s after your team went down" % (g.clock - _began))
	ok("they're gone", await until(func() -> bool: return m._phase == 6, 45.0))
	t0 = g.clock
	for q in [0.5, 0.9, 1.2, 1.2, 1.2]:
		await secs(q)
		await snap("j_dog_%d" % int((g.clock - t0) * 10.0))
	ok("Bruno gets everybody up", await until(func() -> bool: return g.squad().all(func(u): return not u.downed), 30.0) and g.squad().size() == 4, "%.0f s, %d of yours" % [g.clock - t0, g.squad().size()])
	ok("you have your own gun again", await until(func() -> bool: return not g.lent and g.me.slot == 0, 3.0))
	ok("the helicopter takes you", await until(func() -> bool: return g.uses.any(func(u): return str(u["id"]) == "board"), 30.0), "%.0f s after the jets" % (g.clock - t0))
	await snap("k_ready")
	if _dts.size() > 50:
		_dts.sort()
		print("RALLY %d frames, %.1f ms in the middle, %.1f at the slow end (95%%)" % [_dts.size(), _dts[_dts.size() / 2], _dts[int(_dts.size() * 0.95)]])
	print("RALLY CHECK done, %d wrong" % bad)
	st.quit_game()
