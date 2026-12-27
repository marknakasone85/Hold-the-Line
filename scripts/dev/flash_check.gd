extends SceneTree
## Flash in level 7, as two children asked for it (2026-12-26): you see what he does right at the start, he fights by himself, F has a scene of
## its own, no leaf is no reason to stop, he's at the bulldozers before you, the last driver gets his slap, and the keys lead to the rescue.
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/flash_check.gd -- --line-hands --profile=test --no-fx --line-level=7 --line-step=2 --difficulty=easy
##   --line-step=5: the bulldozers and the end      [--looks=<folder>: pictures (needs a window)]

var g: Node
var m: Node
var f: Node
var bad := 0
var out := ""
var n := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func snap(what: String) -> void:
	if out == "":
		return
	n += 1
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/f%02d_%s.jpg" % [out, n, what], 0.9)


func key(what: String, secs := 0.1) -> void:
	var e := InputEventAction.new()
	e.action = what
	e.pressed = true
	Input.parse_input_event(e)
	await wait(secs)
	e = InputEventAction.new()
	e.action = what
	e.pressed = false
	Input.parse_input_event(e)
	await wait(0.05)


## Until `yes` is true, `secs` at most. How long it took, or -1.
func until(yes: Callable, secs: float, every := 0.0, what := "") -> float:
	var t := 0.0
	var s := 0.0
	while t < secs:
		if yes.call():
			return t
		await physics_frame
		t += 1.0 / 60.0
		if every > 0.0 and t >= s:
			s += every
			await snap(what)
	return -1.0


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await physics_frame
	g = current_scene
	m = g.mission
	f = m.flash
	var set_: Node = root.get_node("Settings")
	out = set_.arg("looks")
	var me: Node = g.me
	if m.step == 2:
		await _start(me)
	else:
		await _end(me)
	print("FLASH %d failed" % bad)
	set_.quit_game(bad)


func _start(me: Node) -> void:
	f._own_t = 9999.0          # (his own ideas come later in this test)
	# ---- the first one, for everybody
	ok("a scene shows you what he does, before anybody has shot", await until(func(): return f.filming(), 9.0) >= 0.0)
	var who: Node = f.film.get("who") if f.filming() else null
	var hp: float = me.hp
	var at: Vector3 = me.global_position
	Input.action_press("forward")
	Input.action_press("fire")
	var ammo: int = int(me.gun()["ammo"])
	var left := ammo
	var t := 0.0
	var shot := 0.0
	while f.filming() and t < 14.0:
		left = int(me.gun()["ammo"])
		if f.film["t"] > 5.5:
			Input.action_release("forward")
			Input.action_release("fire")
		await physics_frame
		t += 1.0 / 60.0
		if t > shot:
			shot += 0.7
			await snap("intro")
	Input.action_release("forward")
	Input.action_release("fire")
	ok("it's over after a few seconds", t > 4.0 and t < 9.5, "%.1f s" % t)
	ok("SLAP", is_instance_valid(who) == false or not who.alive)
	ok("your keys do nothing meanwhile", me.global_position.distance_to(at) < 1.0 and left == ammo, "%.1f m, %d shots" % [me.global_position.distance_to(at), ammo - left])
	ok("and nobody hurts you", me.hp >= hp)
	await until(func(): return f.job == "idle", 6.0)
	ok("no leaf was used for that", f.leaves == 5)
	# ---- F
	var foe: Node = _somebody(me, 14.0)
	await wait(0.3)
	_look_at(foe)
	await wait(0.2)
	ok("the screen says what F does", m.f_hint().begins_with("F: send Flash"), m.f_hint())
	await key("animal")
	ok("one leaf, off he goes", f.leaves == 4 and f.job == "gone", "%d leaves, %s" % [f.leaves, f.job])
	t = await until(func(): return f.filming(), 9.0)
	ok("F has a scene of its own", t >= 0.0, "after %.1f s" % t)
	await until(func(): return not f.filming(), 6.0, 0.5, "mine")
	ok("SLAP", not is_instance_valid(foe) or not foe.alive)
	await until(func(): return f.job == "idle", 6.0)
	# ---- Space skips it
	foe = _somebody(me, 13.0)
	await wait(0.3)
	_look_at(foe)
	await wait(0.2)
	await key("animal")
	await until(func(): return f.filming(), 9.0)
	await wait(0.7)
	var many: int = me.grenades
	var packs: int = g.shots._packs.size()
	await key("boom")
	await key("grenade")
	ok("B and G do nothing while you watch", g.shots._packs.size() == packs and me.grenades == many and f.filming())
	await key("up")
	ok("Space skips it", not f.filming())
	await wait(0.4)
	ok("and you don't jump for it", me.is_on_floor())
	await until(func(): return f.job == "idle", 8.0)
	ok("and he does it all the same", not is_instance_valid(foe) or not foe.alive)
	ok("he's back with you", f.job == "idle", f.job)
	# ---- no leaves
	f.leaves = 0
	foe = _somebody(me, 13.0)
	await wait(0.3)
	_look_at(foe)
	await wait(0.2)
	await key("animal")
	ok("without a leaf he does it too", f.job == "gone" and f.nap > 15.0, "nap %.0f s, %s, %s, looking at %s" % [f.nap, f.job, str(f._own), str(f.look().get("kind", "-"))])
	await until(func(): return f.job == "idle", 12.0)
	f.skip()
	await wait(0.1)
	ok("and then he has a nap", str(m.helper()["now"]).contains("nap"), str(m.helper()["now"]))
	await key("animal")
	ok("F says so", f.job == "idle")
	g.finds.add("leaf", me.global_position + Vector3(0, 1.6, 0))
	await wait(0.3)
	ok("a leaf wakes him up", f.nap == 0.0 and f.leaves == 2, "%d leaves" % f.leaves)
	# ---- nobody there: he goes up and looks, and comes down again when you need him
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	g._pitch = 0.9
	await wait(0.4)
	await key("animal")
	await until(func(): return f.job == "up", 3.0)
	ok("with nobody in sight he goes up and looks", f.job == "up", f.job)
	foe = _somebody(me, 13.0)
	await wait(0.3)
	_look_at(foe)
	await wait(0.2)
	await key("animal")
	ok("and comes down when you see somebody", f.job == "gone" and f._who == foe, f.job)
	await until(func(): return f.job == "idle", 12.0)
	f.skip()
	f.leaves = 3
	# ---- by himself
	var before: int = f.leaves
	for i in 3:
		foe = _somebody(me, 16.0 + i * 3)
		foe.hp = 900.0
		foe.brain.alert(me.global_position, true)
	me.max_hp = 90000.0
	me.hp = 90000.0
	f._own_t = 1.0
	t = await until(func(): return f._own and f.job in ["tiptoe", "slap"], 8.0)
	ok("in a fight he goes after one by himself", t >= 0.0, "%.1f s" % t)
	await until(func(): return f.job == "proud", 9.0)
	ok("and it costs no leaf", f.leaves == before)
	ok("no scene for that, you're busy", not f.filming())


func _end(me: Node) -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	await wait(0.4)
	var first: Node3D = m.level.props["dozers"][0]
	ok("he's at the bulldozers before you", f.job == "wait" and f.node.global_position.distance_to(first.global_position) < 7.5, "%.1f m from the first one" % f.node.global_position.distance_to(first.global_position))
	var p: Vector3 = m._by(first.global_position, Vector3(7, 0, -5))
	me.global_position = p + Vector3(0, 0.2, 0)
	for u in g.squad():
		u.global_position = m._by(p, Vector3(2.0, 0, 1.0)) + Vector3(0, 0.2, 0)
	_look_at(f.node)
	await wait(0.8)
	await snap("he_waits")
	for grp in ["dozer", "fuel"]:
		for t in m._targets[grp]:
			m.drop_target(t, true)
	var t := await until(func(): return f.filming(), 12.0)
	ok("when the last one burns, there's somebody behind you", t >= 0.0, "after %.1f s" % t)
	var who: Node = m._foreman
	ok("nobody has to be afraid", me.hp > 0.0 and g.is_protected(me))
	t = await until(func(): return not f.filming(), 14.0, 0.6, "driver")
	ok("SLAP", not is_instance_valid(who) or not who.alive, "%.1f s" % t)
	ok("and on it goes", await until(func(): return m.step == 6, 5.0) >= 0.0 and not g.calm)
	# ---- the keys
	m._skip_to(7)
	m._phase = 2
	g.uses.append({"id": "safe", "pos": me.global_position, "r": 3.0, "text": "", "secs": 1.0})
	m.on_use(g.uses[-1])
	ok("in the safe there are keys", m.title.contains("Keys"), m.title)
	t = await until(func(): return is_instance_valid(m.farewell), 12.0)
	ok("then comes the rescue", t > 4.0 and m.farewell.get_script().resource_path.ends_with("rescue.gd"), "after %.1f s" % t)
	var cuts := {}
	var film: Node = m.farewell
	var s := 0.0
	var shot := 0.0
	while is_instance_valid(film) and film._on and s < 70.0:
		cuts[film._cut] = true
		await process_frame
		s += 1.0 / 60.0 if out == "" else 0.0
		if out != "" and is_instance_valid(film) and film.is_inside_tree() and film._all_t > shot:
			shot += 1.5
			await snap("rescue")
	ok("all six pictures", cuts.size() == 6, str(cuts.keys()))
	await wait(0.5)
	ok("and then the wall map", m.done and g.hud.get_children().any(func(c): return c.get_script() and c.get_script().resource_path.ends_with("wall_map.gd")))


func _somebody(me: Node, far: float) -> Node:
	for u in g.foes():
		if u.global_position.distance_to(me.global_position) < 60.0:
			g.fighters.erase(u)
			u.queue_free()
	var best := Vector3.INF
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var q: Vector3 = m._by(me.global_position + Vector3(sin(a), 0, cos(a)) * far)
		if q.distance_to(me.global_position) > far * 0.6 and g.clear_line(me.eye(), q + Vector3(0, 1.2, 0)):
			best = q
			break
	if best == Vector3.INF:
		best = m._by(me.global_position + Vector3(0, 0, far))
	var foe: Node = m._put("e_rifle", "guard", best, best - me.global_position)
	foe.hp = 9000.0                        # (the squad is good at this: nobody may be quicker than Flash here)
	return foe


func _look_at(u: Node3D) -> void:
	var d: Vector3 = u.global_position + Vector3(0, 1.0, 0) - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())
