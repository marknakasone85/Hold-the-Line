extends SceneTree
## Everybody who's caught: is he there, does E find him, does the scene run, does he come along, does he lie there at the end? Real keys.
##   godot --headless --path . -s res://scripts/dev/capture_show.gd -- --line-hands --profile=test_cap --line-level=3|5|6|8|11|13 --line-step=5|6|7|5|5|4 --no-fx
## --looks=<folder>: pictures of all of it (needs a window; a hidden one will do). --skip: Space in the middle of the scene.
## --bye: only the goodbye, with him in it.
const WHO := {3: "regent", 5: "marshal", 6: "falconer", 8: "colonel", 11: "admiral", 13: "scorn"}
const STEP := {3: 5, 5: 6, 6: 7, 8: 5, 11: 5, 13: 4}
const USE := {5: "cupboard", 11: "desk"}
var bad := 0
var out := ""
var st: Node
var g: Node


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func snap(n: String) -> void:
	if out == "":
		return
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.88)


func key(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)


func until(c: Callable, s: float) -> bool:
	var t0: float = g.clock
	var f := 0
	while not bool(c.call()):
		await physics_frame
		f += 1
		if g.clock - t0 > s or f > s * 200.0:
			return false
	return true


func _run() -> void:
	st = root.get_node("Settings")
	out = st.arg("looks")
	var n := int(st.arg("line-level"))
	var who: String = WHO[n]
	change_scene_to_file("res://scenes/line.tscn")
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	var m: Node = g.mission
	for i in 20:
		await physics_frame
	for u in g.foes():                       # nobody disturbs us
		g.fighters.erase(u)
		u.queue_free()
	ok("level %d is at the right step" % n, m.step == STEP[n], str(m.step))
	if not st.has_arg("bye"):
		await _capture(m, n, who)
	else:
		m.captive(who, m._by(g.me.global_position))
	ok("he's the one for the goodbye", m.villain == who, m.villain)
	await _bye(m, n, who)
	print("CAPTURE level %d done, %d wrong" % [n, bad])
	st.quit_game()


func _capture(m: Node, n: int, who: String) -> void:
	var id: String = USE.get(n, who)
	var u := {}
	for q in g.uses:
		if str(q["id"]) == id:
			u = q
	ok("there's something to press E on", not u.is_empty(), id)
	if u.is_empty():
		return
	var there: Vector3 = m.hideout.global_position if is_instance_valid(m.hideout) else u["pos"]
	var stand: Vector3 = u["pos"] if n == 5 else there          # (in front of the cupboard)
	if n != 13:
		ok("he hides there", is_instance_valid(m.hideout) and m.hideout.who == who and m.hideout.is_visible_in_tree(), str(there))
	print("CAPTURE spot %s, floor under it %.2f" % [str(there), (g.level.near(there) as Vector3).y])
	# walk up to it as near as a person gets
	var best := Vector3.INF
	for r: float in [1.2, 1.6, 2.0, 2.4, 2.8]:
		for k in 16:
			var a := TAU * k / 16.0
			var q: Vector3 = g.level.near(there + Vector3(cos(a), 0, sin(a)) * r)
			var w := 1.0 - (0.0 if g.clear_line(q + Vector3(0, 1.5, 0), there + Vector3(0, 0.9, 0)) else 5.0)
			if best == Vector3.INF or absf(q.distance_to(there) - 1.7) - w < absf(best.distance_to(there) - 1.7) - (1.0 if g.clear_line(best + Vector3(0, 1.5, 0), there + Vector3(0, 0.9, 0)) else -4.0):
				best = q
	if n == 5:
		best = g.level.near(stand)
	g.me.global_position = best + Vector3(0, 0.1, 0)
	g.me.velocity = Vector3.ZERO
	var d := there + Vector3(0, 0.4, 0) - (best + Vector3(0, 1.6, 0))
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.0, 0.3)
	for i in 40:
		await physics_frame
	await snap("%02d_a_hiding" % n)
	if n == 13:
		for i in 60:
			await physics_frame
	key("use", true)
	ok("holding E finds him", await until(func() -> bool: return not g.uses.any(func(q): return str(q["id"]) == id), 6.0))
	key("use", false)
	await process_frame
	ok("everybody watches", m.in_scene() and m.watching() and m.resting())
	ok("nobody can hurt you", g.clock < float(g.safe_until.get(g.me.uid, -1.0)))
	var seen := {}
	var t0 := Time.get_ticks_msec()
	var c0: float = g.clock
	while m.in_scene() and g.clock - c0 < 25.0:
		var f: Node = m.farewell
		var part: float = f._t / float(f.LONG[clampi(f._cut, 0, 3)])
		for q: Array in [[0, 0.25], [0, 0.85], [1, 0.6], [2, 0.12], [2, 0.7], [3, 0.35], [3, 0.8]]:
			if f._cut == q[0] and part > float(q[1]) and not seen.has(q):
				seen[q] = true
				await snap("%02d_b%d_%d" % [n, q[0], int(float(q[1]) * 100)])
		if m.in_scene() and st.has_arg("skip") and f._cut == 2:
			key("up", true)
			await physics_frame
			key("up", false)
		await physics_frame
	ok("the scene ends by itself", not m.in_scene(), "%.1f s, %d pictures" % [g.clock - c0, seen.size()])
	for i in 6:
		await physics_frame
	ok("he's yours now, and you see him", is_instance_valid(m.prisoner) and m.prisoner.visible and m.prisoner.who == who)
	ok("he isn't in his hiding place any more", not is_instance_valid(m.hideout))
	var free := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.2
	cap.height = 1.4
	free.shape = cap
	free.collision_mask = 1
	free.transform = Transform3D(Basis(), m.prisoner.global_position + Vector3(0, 1.05, 0))
	ok("he doesn't stand in the furniture", g.get_world_3d().direct_space_state.intersect_shape(free, 1).is_empty(), str(m.prisoner.global_position))
	for i in 30:
		await physics_frame
	await snap("%02d_c_yours" % n)
	ok("your keys work again", not m.resting() and g.me.visible)
	print("CAPTURE tasks %s, step %d, aim %s" % [str(m.tasks), m.step, m.aim_name])


func _bye(m: Node, n: int, who: String) -> void:
	if n == 13:
		if out == "":
			return
		# only the picture with everybody in it
		var fin: Node3D = (load("res://scripts/line/finale.gd") as GDScript).new()
		g.add_child(fin)
		m.farewell = fin
		g.set_process(false)
		fin.play(g, "", "")
		for i in 3:
			fin._next()
		for i in 90:
			fin.camera(1.0 / 30.0)
		await snap("13_d_everybody")
		fin._end()
		return
	var kind := m.goodbye() as String
	ok("there's an animal to say goodbye to", kind != "", kind)
	g.me.global_position = m._by(m._spot({3: "cabin", 5: "landing", 6: "exit", 8: "exit", 11: "station"}[n])) + Vector3(0, 0.1, 0)
	for i in 20:
		await physics_frame
	var f: Node3D = (load("res://scripts/line/farewell.gd") as GDScript).new()
	m.done = true
	g.playing = false
	g.add_child(f)
	m.farewell = f
	g.set_process(false)
	f.play(g, kind, m.animal_name)
	ok("he lies there, tied up", is_instance_valid(f._him) and f._him.st["pose"] == "tied")
	for c in f._order:
		for i in int(float(f.CUTS[c]) * (0.6 if c < 3 or c == 4 else 0.5) * 30.0):
			f.camera(1.0 / 30.0)
		await snap("%02d_d%d" % [n, c])
		if c != 3:
			f._next()
	ok("they take him with them", f._him.st["pose"] == "dragged")
	f._end()
