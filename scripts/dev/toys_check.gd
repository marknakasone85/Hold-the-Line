extends SceneTree
## Level 9, step 3: the boxes that say TOYS, with the real keys. Does somebody knock, does E open all three, do they all come out and get home, does
## nobody attack before that, and is it clear afterwards what the quokkas bring you?
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/toys_check.gd -- --line-hands --profile=test_toys --line-level=9 --line-step=3 --no-fx
## --looks=<folder>: pictures (needs a window; a hidden one will do).
var bad := 0
var g: Node
var m: Node
var out := ""


func _initialize() -> void:
	_run.call_deferred()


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


## Walks there with the real key, along the walking map.
func walk(p: Vector3, near: float, limit := 40.0) -> bool:
	var t0: float = g.clock
	while Vector2(g.me.global_position.x - p.x, g.me.global_position.z - p.z).length() > near:
		var way: PackedVector3Array = g.level.path(g.me.global_position, p)
		var to: Vector3 = way[1] if way.size() > 1 else p
		if way.size() > 2 and Vector2(to.x - g.me.global_position.x, to.z - g.me.global_position.z).length() < 0.5:
			to = way[2]
		face(to + Vector3(0, 1.5, 0))
		key("forward", true)
		await physics_frame
		await physics_frame
		if g.clock - t0 > limit:
			break
	key("forward", false)
	return Vector2(g.me.global_position.x - p.x, g.me.global_position.z - p.z).length() <= near + 0.1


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
	await secs(1.0)
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	g.me.global_position = m._by(m._spot("quay"))
	ok("three boxes with somebody in them", g.level.props["toys"].size() == 3 and m.toys != null)
	var t0: float = g.clock
	while m._phase == 0 and g.clock - t0 < 20.0:
		await physics_frame
	ok("the quay is yours", m._phase == 1, str(m._phase))
	await secs(0.5)
	await snap("1_the_quay_is_yours")
	await secs(34.0)
	ok("nobody attacks while they're locked up", m._phase == 1 and g.foes().is_empty(), "%d enemies, phase %d" % [g.foes().size(), m._phase])
	ok("the list says what to do", str(m.tasks[1][0]).contains("0 of 3") and g.uses.filter(func(u): return str(u["id"]).begins_with("toys")).size() == 3, str(m.tasks))
	for i in 3:
		var q: Array = g.level.spots["toys"][i]
		var deep: Vector3 = (q[0] as Vector3) - (q[1] as Vector3) * 3.0
		ok("no way into box %d while it's shut" % (i + 1), g.level.path(q[0], deep).is_empty(), str(g.level.path(q[0], deep)))
	var names := ["quokkas", "wallabies", "wombat"]
	for k in 3:
		var left: Array = range(3).filter(func(i): return not m.toys.gone[i])
		left.sort_custom(func(a, b): return (g.level.spots["toys"][a][0] as Vector3).distance_to(g.me.global_position) < (g.level.spots["toys"][b][0] as Vector3).distance_to(g.me.global_position))
		var i: int = left[0]
		var s: Array = g.level.spots["toys"][i]
		if out != "":          # what you see when you come up to it
			await walk((s[0] as Vector3) + (s[1] as Vector3) * 3.4, 0.6)
			face((s[2] as Vector3) + Vector3(0, 1.0, 0))
			t0 = g.clock
			while not m.toys.knocking(i) and g.clock - t0 < 6.0:
				await physics_frame
			await secs(0.25)
			await snap("2_box%d_shut" % (k + 1))
		ok("you get to the doors of box %d" % (i + 1), await walk(s[0], 0.9), str(g.me.global_position.snappedf(0.1)))
		face((s[2] as Vector3) + Vector3(0, 0.6, 0))
		# shut: nobody walks through the doors
		key("forward", true)
		await secs(0.7)
		key("forward", false)
		ok("shut doors are a wall", ((g.me.global_position - (s[0] as Vector3)) as Vector3).dot(s[1]) > -0.7, "%.2f" % ((g.me.global_position - (s[0] as Vector3)) as Vector3).dot(s[1]))
		key("use", true)
		t0 = g.clock
		while not m.toys.gone[i] and g.clock - t0 < 4.0:
			await physics_frame
		key("use", false)
		ok("E opens it", m.toys.gone[i] and m._open == k + 1, "%.1f s" % (g.clock - t0))
		await secs(0.1)
		ok("you see it from close by", g.hud.helper.filming(), str(g.hud.helper.film.get("words", "")))
		await secs(1.4)
		await snap("3_box%d_%s_a" % [k + 1, names[k]])
		await secs(1.5)
		await snap("3_box%d_%s_b" % [k + 1, names[k]])
		await secs(1.5)
		await snap("3_box%d_%s_c" % [k + 1, names[k]])
		var mine: Array = m.toys.list.filter(func(a): return a["box"] == i)
		ok("they're out", mine.all(func(a): return a["rides"] or (a["node"].global_position - (s[0] as Vector3)).dot(s[1]) > 0.3), str(mine.map(func(a): return "%s %s" % [a["state"], str(a["node"].global_position.snappedf(0.1))])))
		await secs(2.4)
		await snap("4_box%d_after" % (k + 1))
		ok("nobody attacks yet", g.foes().is_empty(), str(g.foes().size()))
		ok("now there's a way in and out", g.level.path(s[0], (s[0] as Vector3) - (s[1] as Vector3) * 3.0).size() > 1)
	ok("the list ticks it off", m.tasks[1][1] and str(m.tasks[1][0]).contains("3 of 3"), str(m.tasks))
	# the quokkas come, and say what they're for
	t0 = g.clock
	var film := false
	var card := false
	var tag := false
	var got := false
	var n0: int = g.me.grenades
	while g.clock - t0 < 45.0 and not (film and card and got and tag):
		if g.hud.helper.filming() and not film:
			film = true
			print("FILM at %.1f: %s" % [g.clock - t0, g.hud.helper.film["words"]])
			await secs(1.2)
			await snap("5_a_present")
		if g.hud.helper.meeting() and g.hud.helper.showing == "quokka" and not card:
			card = true
			await secs(0.6)
			await snap("6_their_card")
		if (g.hud.helper.now().get("more", []) as Array).any(func(o): return str(o[1]).contains("GRENADE")) and not tag:
			tag = true
		if g.hud._got.any(func(q): return str(q[1]).contains("quokka")):
			got = true
			await secs(0.15)
			await snap("7_got_it")
		var q: Array = m.quokkas.list.filter(func(o): return o["state"] == "offers")
		if card and not q.is_empty() and not g.hud.helper.filming() and g.clock - t0 > 8.0:
			await walk(q[0]["node"].global_position, 1.3, 6.0)
			face(q[0]["node"].global_position + Vector3(0, 0.3, 0))
		await physics_frame
	t0 = g.clock
	var second := false
	while g.clock - t0 < 14.0:          # the next one, as you see it while you play
		var q: Array = m.quokkas.list.filter(func(o): return o["state"] in ["coming", "offers"] and o["node"].global_position.distance_to(g.me.global_position) < 5.0 and o["node"].global_position.distance_to(g.me.global_position) > 1.9)
		if not q.is_empty() and not g.hud.helper.filming():
			face(q[0]["node"].global_position + Vector3(0, 0.6, 0))
			await secs(0.3)
			await snap("6b_for_you")
			second = true
			break
		await physics_frame
	ok("the next one isn't long in coming", second, "%.0f s" % (g.clock - t0))
	ok("a scene with the first present", film)
	ok("their own card says what they bring", card)
	ok("a name over the one that brings something", tag)
	ok("walking up to it gives you the grenade, and says so", got and g.me.grenades > n0, "%d -> %d" % [n0, g.me.grenades])
	t0 = g.clock
	while m._phase == 1 and g.clock - t0 < 40.0:
		await physics_frame
	ok("then they come for the boxes", m._phase == 2, "phase %d after %.0f s" % [m._phase, g.clock - t0])
	await secs(6.0)
	g.safe_until[g.me.uid] = g.clock + 999.0
	var home: Array = m.toys.list.filter(func(a): return a["rides"] or a["state"] == "home")
	ok("everybody you let out is safely behind something", home.size() == m.toys.list.size(), str(m.toys.list.map(func(a): return a["state"])))
	await snap("8_the_attack")
	# Matilda's card is back afterwards
	await secs(6.0)
	ok("and Matilda's card is back", str(g.hud.helper.now().get("kind", "")) == "kangaroo", str(g.hud.helper.now().get("kind", "")))
	print("TOYS CHECK done, %d wrong" % bad)
	st.quit_game()
