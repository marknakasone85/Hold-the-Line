extends SceneTree
## Level 13, the last stand: the mountain opens and hundreds come. Do they look right, can you hit them, do they keep coming, and then the jets?
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/army_check.gd -- --line-hands --profile=test_army --line-level=13 --line-step=6 --no-fx
## --looks=<folder>: pictures (needs a window; a hidden one will do). --only-looks: no checks, just the pictures.
var bad := 0
var g: Node
var m: Node
var out := ""


func _initialize() -> void:
	if DisplayServer.get_name() != "headless":          # somebody may be working on this Mac: this window never takes their keys or their mouse
		root.unfocusable = true
		root.position = Vector2i(-6000, 200)
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(g) and is_instance_valid(g.get("me")) and m != null and m._phase in [3, 4]:          # he stands in the open, where nobody would: he has to last till the end
		g.me.hp = g.me.max_hp
	return false


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func secs(s: float) -> void:
	var t: float = g.clock + s
	while g.clock < t:
		await physics_frame


func snap(n: String) -> void:
	if out == "":
		return
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.9)


func key(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)


func face(p: Vector3) -> void:
	var d: Vector3 = p - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.4, 1.4)


func clear_foes() -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()


func _run() -> void:
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	change_scene_to_file("res://scenes/line.tscn")
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	m = g.mission
	g.me.global_position = m._by(m._spot("pad"))
	g.safe_until[g.me.uid] = g.clock + 9999.0
	var t0: float = g.clock
	while m._phase < 3 and g.clock - t0 < 60.0:
		clear_foes()
		await physics_frame
	ok("the mountain opens", m._phase == 3, "phase %d after %.0f s" % [m._phase, g.clock - t0])
	var h: Node = m._horde
	var many: int = h.left()
	for k in 5:          # the pictures of the mountain
		await secs(1.6)
		await snap("film_%d" % k)
	t0 = g.clock
	while m.film() and g.clock - t0 < 12.0:
		await physics_frame
	await secs(0.8)
	ok("you're told where to go", str(m.aim_name).contains("gun") and m.aim != Vector3.INF, "%s, %.0f m away" % [m.aim_name, m.aim.distance_to(g.me.global_position) if m.aim != Vector3.INF else -1.0])
	await snap("b0_from_the_middle")
	if out != "":          # what you see when you walk to an edge and don't shoot yet
		for q in [[Vector3(-7, 0, -26), 0], [Vector3(-16.5, 2.1, -25.5), 2], [Vector3(18, 0, -12), 4]]:
			g.me.global_position = g.level.near(m._spot("pad") + (q[0] as Vector3))
			var w: Dictionary = h.ways[q[1]]
			for k in 20:
				face((h._on(w, float(w["len"]) - 14.0)[0] as Vector3) + Vector3(0, 1.0, 0))
				await physics_frame
			await secs(1.0)
			await snap("b%d_edge" % (int(q[1]) + 1))
	# ---- on a fixed gun, with the real keys
	var gun: Dictionary = {}
	for u in g.uses:
		if str(u["id"]) == "mount" and (u["pos"] as Vector3).distance_to(m.aim) < 0.5:
			gun = u
	g.me.global_position = m._by(gun["pos"])
	await secs(0.3)
	face(gun["pos"])
	key("use", true)
	await secs(0.5)
	key("use", false)
	await secs(0.3)
	ok("E: you're on the gun", g.mounted != null)
	var before: int = h.stopped
	var kills: int = int(g.stats["kills"])
	t0 = g.clock
	var n := 0
	var seen_from := 0
	while g.clock - t0 < 14.0 and g.mounted:
		var p := _someone(h, g.mounted.eye(), 110.0)
		if p != Vector3.INF:
			seen_from += 1
			var d: Vector3 = p - g.mounted.eye()
			g._yaw = atan2(-d.x, -d.z)
			g._pitch = atan2(d.y, Vector2(d.x, d.z).length())
			key("fire", not g.mounted.hot and g.mounted.heat < 0.85)
		await physics_frame
		await physics_frame
		n += 1
		if n in [90, 220, 340]:
			await snap("c_gun_%d" % n)
	key("fire", false)
	ok("you see them from there", seen_from > n * 0.6, "%d of %d moments" % [seen_from, n])
	ok("the fixed gun stops a lot of them", h.stopped - before > 12 and int(g.stats["kills"]) - kills > 8, "%d have fallen, %d of them yours, in 14 s" % [h.stopped - before, int(g.stats["kills"]) - kills])
	key("use", true)
	await physics_frame
	await physics_frame
	key("use", false)
	await secs(0.3)
	ok("E again: off it", g.mounted == null)
	# ---- your own rifle, from the edge
	g.me.global_position = g.level.near(m._spot("pad") + Vector3(-8, 0, -29))
	await secs(0.4)
	kills = int(g.stats["kills"])
	var shots: int = int(g.stats["shots"])
	t0 = g.clock
	n = 0
	while g.clock - t0 < 12.0:
		var p := _someone(h, g.me.eye(), 80.0)
		if p != Vector3.INF:
			face(p)
			key("fire", n % 12 < 7)
		if int(g.me.gun()["ammo"]) == 0:
			key("fire", false)
			key("reload", true)
			await secs(0.1)
			key("reload", false)
			await secs(2.5)
		await physics_frame
		await physics_frame
		n += 1
		if n in [20, 160]:
			await snap("d_rifle_%d" % n)
	key("fire", false)
	ok("your own rifle, too", int(g.stats["kills"]) - kills > 4, "%d with %d shots" % [int(g.stats["kills"]) - kills, int(g.stats["shots"]) - shots])
	# ---- the knife, when one is right in front of you
	var who := -1
	for i in h.n:
		if h.state[i] in [1, 2] and h.s[i] > 0.0 and h.pos[i].distance_to(g.me.global_position) < 40.0 and (who < 0 or h.pos[i].distance_to(g.me.global_position) < h.pos[who].distance_to(g.me.global_position)):
			who = i
	if who >= 0:
		g.me.global_position = h.pos[who] + (g.me.global_position - h.pos[who]).normalized() * 1.5 + Vector3(0, 0.1, 0)
		await secs(0.25)
		face(h.pos[who] + Vector3(0, 1.1, 0))
		var l: int = h.stopped
		key("melee", true)
		await secs(0.1)
		key("melee", false)
		await secs(0.35)
		ok("the knife works on them, too", h.stopped > l, "%d" % (h.stopped - l))
		# and nobody runs through you
		var close := 99.0
		for k in 120:
			await physics_frame
			for i in h.n:
				if h.state[i] in [1, 2] and h.s[i] > 0.0:
					close = minf(close, Vector2(h.pos[i].x - g.me.global_position.x, h.pos[i].z - g.me.global_position.z).length())
		ok("nobody runs through you", close > 0.75, "%.2f m" % close)
		g.me.global_position = g.level.near(m._spot("pad") + Vector3(-8, 0, -29))
	# ---- what they cost (a window only)
	if out != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var w0: Dictionary = h.ways[0]
		var cost := [0.0, 0.0]
		for turn in 6:
			h.visible = turn % 2 == 0
			h.look.visible = h.visible
			for k in 8:
				face(h._on(w0, float(w0["len"]) - 20.0)[0])
				await process_frame
			var t1 := Time.get_ticks_usec()
			for k in 50:
				await process_frame
			cost[turn % 2] += (Time.get_ticks_usec() - t1) / 150000.0
		h.visible = true
		h.look.visible = true
		print("ARMY cost: %.1f ms a frame with them, %.1f without; %d drawn" % [cost[0], cost[1], h.look.drawn])
	# ---- the tanks: behind the first soldiers, and nothing you have gets one
	var first_tank := -INF
	for k in h.trucks.size():
		if h.is_tank(k) and h.trucks[k]["up"]:
			first_tank = maxf(first_tank, float(h.trucks[k]["s"]) - h.ways[h.trucks[k]["way"]]["len"])
	ok("tanks, and they stay behind", first_tank < -20.0, "the nearest is %.0f m down the road" % -first_tank)
	var tk := -1
	for k in h.trucks.size():
		if h.is_tank(k) and h.trucks[k]["up"] and h.trucks[k]["node"].visible:
			tk = k
			break
	if tk >= 0:
		for i in 60:
			m.crowd_hit(g.me, {"truck": tk, "p": h.trucks[tk]["node"].global_position + Vector3(0, 1.2, 0)}, 90.0)
		ok("a whole belt only makes sparks on one", h.trucks[tk]["up"])
	else:
		ok("there's a tank to shoot at", false)
	# ---- a grenade where they are thickest
	before = h.stopped
	var at := Vector3.INF
	for i in h.n:
		if h.state[i] in [1, 2] and h.pos[i].distance_to(g.me.global_position) < 24.0:
			at = h.pos[i]
			break
	if at != Vector3.INF:
		g.shots.explode(at, 190.0, 6.5, g.me, 1)
		await secs(0.35)
		await snap("e_grenade")
		ok("a grenade throws over whoever is near it", h.stopped > before, "%d" % (h.stopped - before))
	# ---- they keep coming
	t0 = g.clock
	var low := 9999
	var most := 0
	while m._phase == 3 and g.clock - t0 < 170.0:          # (at the end your team goes down and the animals take over: rally_check.gd. Here nobody presses anything, and it goes on all the same)
		await secs(1.0)
		if not m.rally.ran():
			low = mini(low, h.left())
		most = maxi(most, g.foes().size())
		if int(g.clock - t0) % (6 if out == "" else 12) == 0:
			g.me.hp = g.me.max_hp
			print("ARMY t=%.0f fight %.0f: %d on their way, %d stopped, %d near the top, %d real ones, line %.0f m, squad %s, fps %d" % [g.clock - t0, m._fight_t, h.left(), h.stopped, h.near_top(26.0), g.foes().size(), h.line, str(g.squad().map(func(u): return "%s %d" % [u.kit_id, int(u.hp)])), Engine.get_frames_per_second()])
			face(_someone(h, g.me.eye(), 120.0))
			await snap("f_%02d" % int(g.clock - t0))
	ok("they keep coming", low > many * 0.85, "never fewer than %d of %d" % [low, many])
	ok("not too many real ones at once", most <= int(m._army_of()["up"]) + 7, str(most))
	ok("then they're over you", m._phase == 4, "after %.0f s" % m._fight_t)
	await secs(3.0)
	await snap("g_overrun")
	t0 = g.clock
	while m._phase == 4 and g.clock - t0 < 20.0:
		await physics_frame
	ok("and then the jets", m._phase == 5)
	before = h.stopped
	for k in 9:
		await secs(2.6)
		await snap("h_jets_%d" % k)
	ok("the bombs take most of them", h.stopped - before > many * 0.4, "%d of %d" % [h.stopped - before, many])
	t0 = g.clock
	while m._phase == 5 and g.clock - t0 < 30.0:
		await physics_frame
	var tanks: Array = range(h.trucks.size()).filter(func(k: int) -> bool: return h.is_tank(k))
	var up: Array = tanks.filter(func(k: int) -> bool: return h.trucks[k]["up"])
	ok("the jets got every tank", tanks.size() >= 10 and up.is_empty(), "%d of %d" % [tanks.size() - up.size(), tanks.size()])
	ok("the line held", m._phase == 6, str(m._phase))
	t0 = g.clock
	while m.rally.stage != m.rally.DONE and g.clock - t0 < 40.0:
		await physics_frame
	ok("and you're on your feet", g.me.active() and g.squad().filter(func(u): return u.downed).is_empty(), "hp %.0f" % g.me.hp)
	await secs(2.0)
	await snap("i_after")
	print("ARMY CHECK done, %d wrong" % bad)
	st.quit_game()


## Somebody you can see from there, for your gun.
func _someone(h: Node, from: Vector3, far: float) -> Vector3:
	var best := Vector3.INF
	for i in range(0, h.n, 3):
		if h.state[i] in [1, 2] and h.s[i] > 0.0:
			var p: Vector3 = h.pos[i] + Vector3(0, 1.1, 0)
			if p.distance_to(from) < minf(far, best.distance_to(from) if best != Vector3.INF else far) and g.clear_line(from, p):
				best = p
	return best if best != Vector3.INF else Vector3.INF
