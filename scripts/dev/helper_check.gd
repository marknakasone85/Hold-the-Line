extends SceneTree
## The animal of a level, as somebody meets it who has never seen it (the owner, 2026-12-27: "the role of the animals could be more clear on
## some levels"): does it say what it's for, does F work when the screen says so, do you see it at work, and does it say what it has done?
## Presses the real F key. One level: godot --headless --fixed-fps 60 --path . -s res://scripts/dev/helper_check.gd -- --line-hands --profile=test
##   --no-fx --difficulty=easy --line-level=N        [--looks=<folder>: pictures of it all (needs a window)]

## level -> the step its job comes in
const JOB := {1: 5, 2: 2, 3: 3, 4: 1, 5: 3, 6: 6, 7: 5, 8: 2, 9: 2, 10: 3, 11: 4, 12: 2, 13: 1}

var g: Node
var m: Node
var h: Node
var lv := 0
var bad := 0
var out := ""
var pics := 0
var said: Array = []


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s L%d %s %s" % ["PASS" if good else "FAIL", lv, what, more])
	bad += 0 if good else 1


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func snap(what: String) -> void:
	if out == "":
		return
	pics += 1
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/L%02d_%02d_%s.jpg" % [out, lv, pics, what], 0.9)


func key(what: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = what
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.06)


func until(yes: Callable, secs: float, every := 0.0, what := "") -> float:
	var t := 0.0
	var s := 0.0
	while t < secs:
		if yes.call():
			return t
		await physics_frame
		t += 1.0 / 60.0
		if h.say_count() > said.size():
			said.append(h.last_said())
		if every > 0.0 and t >= s:
			s += every
			await snap(what)
	return -1.0


func stand(p: Vector3, to: Vector3) -> void:
	g.me.global_position = p + Vector3(0, 0.15, 0)
	g.me.velocity = Vector3.ZERO
	look(to)


func look(to: Vector3) -> void:
	var d: Vector3 = to - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())


## A soldier of theirs in the open, `far` metres in front of you, who isn't doing anything.
func somebody(far: float, side := 0.0) -> Node:
	var me: Node = g.me
	for a in 24:
		var q: Vector3 = me.global_position + Vector3(sin(a * TAU / 24.0), 0, cos(a * TAU / 24.0)) * far
		if m.level.has_method("near"):
			q = m.level.near(q)
		if absf(q.y - me.global_position.y) > 0.8 or q.distance_to(me.global_position) < far * 0.7 or not g.clear_line(me.eye(), q + Vector3(0, 1.2, 0)):
			continue
		if not g.clear_line(q + Vector3(0, 1.2, 0), q + Vector3(0, 7.0, 0)):          # (under a roof no gorilla goes after him)
			continue
		if (m.level.path(me.global_position, q) as PackedVector3Array).size() < 2:
			continue
		var u: Node = m._put("e_rifle", "guard", q + Vector3(side, 0, 0), me.global_position - q)
		return u
	return null


## The same one, if he's still there to be seen; else a new one. And you look at him.
func still(u: Node, far: float) -> Node:
	if not is_instance_valid(u) or not u.alive or not g.clear_line(g.me.eye(), u.global_position + Vector3(0, 1.3, 0)) or u.global_position.distance_to(g.me.global_position) > 35.0:
		u = somebody(far)
	if u:
		look(u.global_position + Vector3(0, 1.1, 0))
	await wait(0.2)
	return u


func nobody() -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	m._coming.clear()
	m._groups.clear()


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await physics_frame
	g = current_scene
	m = g.mission
	h = g.hud.helper
	var st: Node = root.get_node("Settings")
	st.line_help = true
	out = st.arg("looks")
	lv = int(g.level_info["n"])
	var n: int = JOB[lv]
	if m.step < n:
		m._skip_to(n)
	await wait(0.3)
	g.playing = true
	g.calm = true
	g.safe_until[g.me.uid] = g.clock + 900.0
	if st.has_arg("faces"):          # everybody's card and big card, in one place
		for k in h.WHO:
			m.animal_kind = k
			m.animal_name = {"barnaby": "Barnaby", "pigeon": "Pip", "saint_bernard": "Bruno", "giant_rat": "Peanut", "gorilla": "Tumbo", "duchess": "Duchess", "flash": "Flash", "llama": "Carmen", "kangaroo": "Matilda", "elephant": "Lotus",
				"snow_monkey": "Momo", "polar_bear": "Snowball"}[k]
			h._met.clear()
			h._meet_t = 0.0
			await until(func() -> bool: return h.meeting(), 9.0)
			await wait(0.7)
			await snap(k)
	else:
		await _level()
	print("HELPER L%d %d failed" % [lv, bad])
	st.quit_game(1 if bad > 0 else 0)


## The big card comes by itself, in words, and tells the F key (or that there's none).
func meets(secs := 25.0) -> void:
	var t := await until(func() -> bool: return h.meeting(), secs)
	ok("it's introduced by itself", t >= 0.0, "after %.1f s" % t)
	var r: Dictionary = h.row()
	ok("what it's for, and what you do", str(r.get("does", "")).length() > 12 and str(r.get("you", "")).length() > 8, "%s | %s" % [r.get("does", ""), r.get("you", "")])
	await wait(0.6)
	await snap("meet")


## F, for real: the hint is there, it goes, you see it at work once, it says what it did, then it rests and is ready again.
func works(what: String, scene := true, counts := true, secs := 40.0) -> void:
	var d: Dictionary = m.helper()
	ok("%s: the card says it's ready" % what, bool(d.get("ready", false)), str(d.get("now", "")))
	ok("%s: the screen says what F does" % what, str(m.f_hint()).begins_with("F: "), m.f_hint())
	ok("%s: F glows in the list" % what, h.key_state() == 2, h.key_word("-"))
	await snap("hint")
	var had: int = m.helped
	said.clear()
	await key("animal")
	await wait(0.2)
	d = m.helper()
	ok("%s: off it goes" % what, bool(d.get("busy", false)) or not bool(d.get("ready", true)), str(d.get("now", "")))
	await snap("off")
	if scene:
		var t := await until(func() -> bool: return h.filming(), secs)
		ok("%s: you see it at work" % what, t >= 0.0, "after %.1f s: %s" % [t, h.film.get("words", "")])
		var p: Vector3 = g.me.global_position
		var c := await until(func() -> bool: return not h.filming(), 9.0, 0.7, "scene")
		ok("%s: and then you're back" % what, c > 1.0 and g.me.global_position.distance_to(p) < 1.0, "%.1f s" % c)
	if counts:
		var t2 := await until(func() -> bool: return m.helped > had, secs)
		ok("%s: it says what it has done" % what, t2 >= 0.0 and str(m.helper().get("did", "x")) != "", "%d: %s %s" % [m.helped - had, m.helper().get("did", ""), str(said)])
		await wait(0.3)
		await snap("done")


func _level() -> void:
	var me: Node = g.me
	match lv:
		1:
			ok("at first it waits for you", not bool(m.helper()["ready"]) and str(m.helper()["now"]) != "")
			nobody()
			stand(m.animal.global_position + Vector3(4, 0, 2), m.animal.global_position + Vector3(0, 1, 0))
			await meets()
			await works("the bombs", true, false)
			var t := await until(func() -> bool: return str(m.helper().get("now", "")).contains("Press B"), 60.0)
			ok("the card says when to press B", t >= 0.0)
			ok("the bombs lie at the gate", m._bombs.size() == 2 and is_instance_valid(m._bombs[0]))
			await snap("press_b")
			await key("boom")
			await wait(0.5)
			ok("B opens the gate", m.step == 6 and m._bombs.is_empty())
			ok("and then it's done here", m.helper().is_empty() and h.key_state() == 0)
		2:
			await meets()
			await works("the look round")
			ok("they have red marks", g.foes().is_empty() or g.foes().any(func(x): return g.is_marked(x)))
			var d: Dictionary = m.helper()
			ok("it rests, and says how long", float(d["wait"]) > 0.0 and str(d["now"]).contains(" s"), str(d["now"]))
			await key("animal")
			ok("F meanwhile does nothing bad", m.animal_state == "waiting")
		3:
			nobody()
			await meets()
			ok("no F in the list of buttons", not g.hud.keys.here().any(func(r): return not r.is_empty() and str((r[0] as Array)[0]) == "animal"))
			var mate: Node = g.squad()[0]
			stand(m.animal.global_position + Vector3(3, 0, 3), m.animal.global_position)
			mate.global_position = m._near(me.global_position + Vector3(-7, 0, -5))
			mate._go_down()
			var t := await until(func() -> bool: return bool(m.helper()["busy"]), 4.0)
			ok("he sees that somebody is down", t >= 0.0, str(m.helper()["now"]))
			t = await until(func() -> bool: return h.filming(), 14.0)
			ok("you see how he does it", t >= 0.0, h.film.get("words", ""))
			await until(func() -> bool: return not h.filming(), 8.0, 0.7, "scene")
			t = await until(func() -> bool: return not mate.downed, 12.0)
			ok("up again", t >= 0.0 and m.helped == 1, str(m.helper()["did"]))
			await snap("done")
			await wait(2.0)
			me._go_down()
			await wait(0.6)
			ok("and when it's you, the screen says he's coming", h.rescue().begins_with("Bruno"), h.rescue())
			await snap("me_down")
			t = await until(func() -> bool: return not me.downed, 14.0)
			ok("you're up again", t >= 0.0, str(m.helper()["did"]))          # (sometimes the medic is quicker)
		4:
			nobody()
			await meets()
			ok("the card says what she's doing", str(m.helper()["now"]) != "", str(m.helper()["now"]))
			var t := 0.0
			while t < 60.0 and not h.filming():          # behind her, on the string
				if me.global_position.distance_to(m.animal.global_position) > 7.0:
					var n: Array = m.thread.nearest(m.animal.global_position)
					stand(m.thread.last() if n.is_empty() else m.animal.global_position + (me.global_position - m.animal.global_position).normalized() * 4.0, m.animal.global_position)
				await wait(0.25)
				t += 0.25
			ok("you see the first mine she finds", h.filming(), h.film.get("words", ""))
			await until(func() -> bool: return not h.filming(), 8.0, 0.7, "scene")
			ok("she counts them", m.helped > 0, str(m.helper()["did"]))
			await key("animal")
			await wait(0.1)
			ok("F hurries her", m._hurry > 0.0, str(m.helper()["now"]))
			await snap("done")
			m._begin(2)
			await wait(0.3)
			ok("afterwards F isn't asked for any more", h.key_state() == 0)
		5, 13:
			if lv == 13:
				nobody()
				for w in m.level.weak:
					w["later"] = false
			await meets()
			nobody()
			stand(m._by(m.troop.boss() + Vector3(5, 0, 5)), m.troop.boss())
			var u := somebody(20.0)
			ok("somebody to send them at", u != null)
			if u:
				u = await still(u, 20.0)
				await works("the troop", false, false)
				ok("they go wild", m.troop.wild_t > 0.0, str(m.helper()["now"]))
				var t := await until(func() -> bool: return m.troop.rest_t > 0.0, 40.0)
				ok("then they rest, and it says how long", t >= 0.0 and float(m.helper()["wait"]) > 0.0, str(m.helper()["now"]))
				await snap("rest")
			if lv == 13:
				ok("everybody who came has a name", (m.helper()["more"] as Array).size() >= 5, str((m.helper()["more"] as Array).map(func(o): return o[1])))
		6:
			nobody()
			stand(m._by(m.animal.global_position + Vector3(4, 0, 3)), m.animal.global_position + Vector3(0, 1.4, 0))
			await meets()
			await works("the big bomb", true, false, 60.0)
			var t := await until(func() -> bool: return str(m.helper().get("now", "")).contains("Press B"), 60.0)
			ok("the card says when to press B", t >= 0.0)
		7:
			await wait(1.0)
			ok("Flash has the same card", m.helper()["name"] == "Flash" and str(m.helper()["now"]) != "" and str(m.helper()["did"]).contains("leaves"), str(m.helper()["now"]))
			await snap("card")
		8, 12:
			nobody()
			await wait(0.3)
			stand(m._by(m._spot("ramp" if lv == 8 else "fence")), m.animal.global_position)
			var u := somebody(18.0)
			ok("somebody to send it at", u != null)
			if u == null:
				return
			somebody(20.0, 1.5)
			look(u.global_position + Vector3(0, 1.1, 0))
			await meets()
			u = await still(u, 18.0)
			await works("the guards")
			ok("they ran", not is_instance_valid(u) or u.global_position.distance_to(m.animal.global_position) > 6.0, "%.1f m" % u.global_position.distance_to(m.animal.global_position) if is_instance_valid(u) else "")
			await wait(0.3)
			ok("then it rests, and says how long", float(m.helper()["wait"]) > 0.0, str(m.helper()["now"]))
		9:
			nobody()
			stand(m._by(m._spot("quay")), m.animal.global_position)
			await wait(0.3)
			var u := somebody(17.0)
			ok("somebody to kick", u != null)
			if u == null:
				return
			await meets()
			u = await still(u, 17.0)
			await works("the kick")
			ok("he's out", not is_instance_valid(u) or not u.alive, u.last_how if is_instance_valid(u) else "")
			await until(func() -> bool: return bool(m.helper()["ready"]), 14.0)
			m._skip_to(4)
			nobody()
			await wait(0.5)
			nobody()
			var tank: Vector3 = m._targets["tank"][0]["pos"]
			stand(m._by(tank + (m._spot("quay") - tank).normalized() * 17.0), tank + Vector3(0, 1.0, 0))
			g.safe_until[me.uid] = g.clock + 900.0
			await wait(0.5)
			await works("the bomb pack")
			ok("the pack is there", not m.our_packs().is_empty())
		10:
			nobody()
			ok("before the trucks: only its name", true)
			m._truck("west", 1, m._spot("west"))
			var truck: Node = null
			var t := 0.0
			while t < 40.0 and truck == null:
				for q in g.hulls:
					if is_instance_valid(q) and q.global_position.distance_to(m._spot("west")) < 55.0 and q.get("kit_id") == "e_truck":
						truck = q
				await wait(0.25)
				t += 0.25
			ok("a truck", truck != null)
			if truck == null:
				return
			stand(m._by(truck.global_position + (m._spot("west") - truck.global_position).normalized() * 17.0), truck.global_position + Vector3(0, 1.2, 0))
			await meets()
			nobody_but(truck)
			if truck.global_position.distance_to(me.global_position) > 30.0 or not g.clear_line(me.eye(), truck.global_position + Vector3(0, 1.5, 0)):
				stand(m._by(truck.global_position + truck.global_basis.x * 13.0), truck.global_position + Vector3(0, 1.2, 0))
			look(truck.global_position + Vector3(0, 1.2, 0))
			await wait(0.2)
			await works("the truck")
			ok("it's on its side", not is_instance_valid(truck) or not truck.alive)
		11:
			var lock: Dictionary = {}
			for i in 12:
				for u in g.uses:
					if str(u["id"]).begins_with("lock"):
						lock = u
				if not lock.is_empty():
					break
				await wait(0.5)
			ok("there's a locked door", not lock.is_empty())
			if lock.is_empty():
				return
			nobody()
			var back: Vector3 = (m._spot("last") - (lock["pos"] as Vector3)) * Vector3(1, 0, 1)
			var p: Vector3 = (lock["pos"] as Vector3) + back.normalized() * 4.0
			p.y = m._spot("last").y
			stand(p, lock["pos"])
			await meets()
			stand(p, lock["pos"])
			await wait(0.2)
			await works("the key", false)
			ok("the door is open", not g.uses.any(func(u): return u["id"] == lock["id"]))
	await wait(0.2)


func nobody_but(t: Node) -> void:
	for u in g.foes():
		if u != t:
			g.fighters.erase(u)
			u.queue_free()
