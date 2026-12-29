extends SceneTree
## Level 9, step 2: the crews on the two cranes. Are all sixteen where they belong, do they stay there, does nobody ever come back?
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/crane_check.gd -- --line-hands --profile=test_crane --line-level=9 --line-step=2 --no-fx
## Then up the first one with the real keys: everybody up there is shot, F on them is refused, the lever is pulled, and nobody has come back.
## --looks=<folder>: pictures (needs a window; a hidden one will do).
var bad := 0
var g: Node
var out := ""
var _shown := 0
var _shown_t := 0.0


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func secs(s: float) -> void:
	var t: float = g.clock + s
	while g.clock < t:
		await physics_frame


func _run() -> void:
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	change_scene_to_file("res://scenes/line.tscn")
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	var m: Node = g.mission
	g.me.global_position = m._spot("pier") + Vector3(0, 0.1, 0)
	await secs(0.5)
	ok("eight on each crane", m._crew[0].size() == 8 and m._crew[1].size() == 8, "%d and %d" % [m._crew[0].size(), m._crew[1].size()])
	var was := []
	for i in 2:
		for u in m._crew[i]:
			was.append([u, u.global_position, i])
	print("CRANE at the start: %s" % str(was.map(func(q): return "%d: %s" % [q[2] + 1, str((q[1] as Vector3).snappedf(0.1))])))
	for u in g.squad():
		u.global_position = m._spot("pier") + Vector3(randf_range(-2, 2), 0.1, 0)
	g.safe_until[g.me.uid] = g.clock + 999.0
	await secs(20.0)
	for q in was:
		var alive: bool = is_instance_valid(q[0]) and q[0].alive
		if not alive or q[0].global_position.distance_to(q[1]) > 1.5:
			ok("he's still where he was", false, "crane %d: %s, now %s, hp %s, how %s" % [q[2] + 1, str(q[1]), str(q[0].global_position) if is_instance_valid(q[0]) else "gone", str(q[0].hp) if is_instance_valid(q[0]) else "", str(q[0].get("last_how")) if is_instance_valid(q[0]) else ""])
	ok("both crews are still there after 20 s", m._crew[0].size() == 8 and m._crew[1].size() == 8, "%d and %d" % [m._crew[0].size(), m._crew[1].size()])
	# those who wait inside can't be seen from the ground: they're for whoever goes up
	for i in 2:
		var c: Vector3 = m._spot("crane_door%d" % i)
		for u in m._crew[i]:
			if int(u.get_meta("perch")) < 2:
				continue
			var from := []
			for k in 48:
				for r in [18.0, 30.0, 45.0, 65.0]:
					var e: Vector3 = c + Vector3(r, 1.6, 0).rotated(Vector3.UP, TAU * k / 48.0)
					if g.clear_line(e, u.chest()) or g.clear_line(e, u.eye()):
						from.append("%.0f m %d°" % [r, k * 7.5])
			ok("crane %d, place %d can't be picked off from the ground" % [i + 1, u.get_meta("perch")], from.size() < 6, "%d of 192 places see him: %s, crouch %.1f" % [from.size(), str(from.slice(0, 5)), u.crouch])
	# everybody up there can be hit from somewhere a person gets to, and whoever can shoot you can be shot at
	for i in 2:
		var stands := {"the lever": m._spot("crane%d" % i), "the door": g.level.near(g.level.crane_stairs(i, 27.9)), "the middle": g.level.near(m._spot("crane%d" % i) + Vector3(1.6, 0, 0.6))}
		for u in m._crew[i]:
			var seen := []
			for nm in stands:
				var e: Vector3 = stands[nm] + Vector3(0, 1.6, 0)
				if g.clear_line(e, u.global_position + Vector3(0, 1.35, 0)):
					seen.append(nm)
			ok("crane %d, place %d can be seen" % [i + 1, u.get_meta("perch")], not seen.is_empty(), str(seen))
		for q in g.level.spots["landing%d" % i]:
			var l: Vector3 = g.level.near(q[0])
			ok("there's a landing", l.distance_to(q[0]) < 0.5 and absf(l.y - q[0].y) < 0.4, "%s, %s" % [str(q[0]), str(l)])
	# wherever an enemy from the quay wants to go, near you while you're up there: it never leads him up
	var other: Node = null
	for u in g.foes():
		if not u in m._crew[0] and not u in m._crew[1]:
			other = u
	var up := 0
	var asked := 0
	for i in 2:
		for k in 4000:
			var h := randf_range(1.3, 28.0)
			var p: Vector3 = g.level.crane_stairs(i, h) + Vector3(randf_range(-9, 9), randf_range(-0.5, 1.5), randf_range(-9, 9)) * (0.0 if k % 5 == 0 else 1.0)
			var to: Vector3 = g.level.near(m.may_go(other, p))
			asked += 1
			if g.level.on_crane(to) >= 0 and to.y > m._spot("crane_door%d" % i).y + 1.4:
				up += 1
				if up < 4:
					print("LEADS UP: %s -> %s" % [str(p), str(to)])
	ok("nobody from the quay is sent up the stairs", other != null and up == 0, "%d of %d places" % [up, asked])
	await _climb(m, 0)
	print("CRANE CHECK done, %d wrong" % bad)
	st.quit_game()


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


## Whoever of them you can see, with the trigger.
func shoot(m: Node, i: int) -> void:
	var t: float = g.clock + 25.0
	while g.clock < t:
		var him: Node = null
		for u in m._crew[i]:
			if is_instance_valid(u) and u.alive and g.can_see(g.me, u) and u.global_position.distance_to(g.me.global_position) < 26.0:
				him = u
				break
		if him == null:
			break
		face(him.chest())
		if out != "" and _shown < 4 and g.clock > _shown_t:
			_shown += 1
			_shown_t = g.clock + 3.0
			await secs(0.12)
			if not is_instance_valid(him):
				continue
			face(him.chest() - Vector3(0, 0.25, 0))
			await snap("fight_%d" % _shown)
		key("fire", true)
		await physics_frame
		await physics_frame
		await physics_frame
		await physics_frame
		await physics_frame
		await physics_frame
		key("fire", false)
		await physics_frame
		if int(g.me.gun()["ammo"]) == 0:
			key("reload", true)
			await secs(0.1)
			key("reload", false)
			await secs(4.0)
	key("fire", false)


func _climb(m: Node, i: int) -> void:
	var door: Vector3 = m._spot("crane_door%d" % i)
	g.me.global_position = door + Vector3(26, 0.1, 14)
	for u in g.squad():
		u.global_position = m._by(g.me.global_position, Vector3(randf_range(-2, 2), 0, 2))
	await secs(1.0)
	face(m._spot("crane%d" % i) + Vector3(0, 1, 0))
	await secs(3.0)
	await snap("1_from_below")
	if out != "":          # the man at the window, from the quay, as you see him with and without the sight
		var best := Vector3.INF
		for k in 72:
			for r in [16.0, 22.0, 28.0, 34.0]:
				var e: Vector3 = g.level.near(door + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * k / 72.0))
				if absf(e.y - door.y) < 0.6 and (best == Vector3.INF or e.distance_to(door) < best.distance_to(door)) and g.clear_line(e + Vector3(0, 1.6, 0), m._crew[i][0].global_position + Vector3(0, 1.35, 0)):
					best = e
		if best != Vector3.INF:
			g.me.global_position = best
			for u in g.squad():
				u.global_position = m._by(best, Vector3(randf_range(-2, 2), 0, 2))
			await secs(0.5)
			while m._crew[i][0].brain.low:
				await physics_frame
			await secs(0.7)
			face(m._crew[i][0].chest())
			await secs(0.1)
			await snap("1b_the_window")
			key("zoom", true)
			await secs(0.1)
			key("zoom", false)
			await secs(0.6)
			face(m._crew[i][0].chest())
			await secs(0.05)
			await snap("1c_through_the_sight")
			key("zoom", true)
			await secs(0.1)
			key("zoom", false)
	var uids: Array = m._crew[i].map(func(u): return u.uid)
	var n0: int = m._crew[i].size()
	# F on one of them: she says no, and he's still everybody's
	face(m._crew[i][0].chest())
	await secs(0.2)
	key("animal", true)
	await secs(0.2)
	key("animal", false)
	m._go_and_kick(m._crew[i][0])
	ok("Matilda isn't sent up the crane", m._kick_at == null)
	g.me.global_position = m._by(door)
	for u in g.squad():
		u.global_position = m._by(door, Vector3(1.5, 0, randf_range(-2, 2)))
	await secs(0.5)
	var top: Vector3 = m._spot("crane%d" % i)
	var pics := {}
	var all_up := 0
	var others := 0
	var t0: float = g.clock
	var h := 0.0
	while h < 27.7 and g.clock - t0 < 150.0 and g.me.active():
		await shoot(m, i)
		h = g.me.global_position.y - door.y
		var way: PackedVector3Array = g.level.path(g.me.global_position, top)
		var p: Vector3 = way[1] if way.size() > 1 else top
		if way.size() > 2 and Vector2(p.x - g.me.global_position.x, p.z - g.me.global_position.z).length() < 0.45:
			p = way[2]
		face(Vector3(p.x, g.me.eye().y + clampf(p.y - g.me.global_position.y, -0.4, 0.5), p.z))
		key("forward", true)
		await physics_frame
		await physics_frame
		all_up = maxi(all_up, g.squad().filter(func(f): return g.level.on_crane(f.global_position) == i and f.global_position.y > door.y + 2.0).size())
		for u in g.foes():
			if u.alive and not u in m._crew[i] and g.level.on_crane(u.global_position) == i and u.global_position.y > door.y + 2.0 and not u.has_meta("told"):
				u.set_meta("told", true)
				print("UP THERE: %s %s at %s, mode %s, tactic %s, goes to %s, set %.1f s ago, on_crane %d, post %s, known %s, me %s" % [u.kit_id, u.uid, str(u.global_position.snappedf(0.1)), u.brain.mode, u.brain.tactic, str(u.brain._path_to), g.clock - u.brain._path_t, g.level.on_crane(u.brain._path_to), str(u.brain.post), str(u.brain.known), str(g.me.global_position)])
		others = maxi(others, g.foes().filter(func(u): return u.alive and not u in m._crew[i] and g.level.on_crane(u.global_position) == i and u.global_position.y > door.y + 2.0).size())
		if h > 14.0 and not pics.has("a"):
			pics["a"] = true
			key("forward", false)
			await secs(0.6)
			await snap("2_on_the_stairs")
			face(g.level.crane_stairs(i, h - 4.0) + Vector3(0, 1, 0))
			await secs(0.4)
			await snap("3_your_team_behind_you")
	key("forward", false)
	ok("up the stairs with the real keys", h >= 27.7, "%.1f of 28 m in %.0f s, me %s" % [h, g.clock - t0, str(g.me.global_position.snappedf(0.1))])
	ok("nobody but the crew is on it", others == 0, "%d" % others)
	ok("your team comes with you", all_up >= 2, "%d of 4 on the stairs at once" % all_up)
	await snap("4_the_door")
	t0 = g.clock
	while not m._crew[i].is_empty() and g.clock - t0 < 60.0:
		await shoot(m, i)
		var left: Array = m._crew[i].filter(func(u): return is_instance_valid(u) and u.alive)
		if left.is_empty():
			break
		var way: PackedVector3Array = g.level.path(g.me.global_position, left[0].global_position)
		if way.size() > 1:
			face(way[1] + Vector3(0, 1.5, 0))
		key("forward", true)
		await secs(0.1)
		key("forward", false)
	ok("all eight are gone", m._crew[i].is_empty(), "%d when you began to climb, %d left" % [n0, m._crew[i].size()])
	ok("the crane is yours, and the lever waits", m._crane[i] == m.TAKEN and g.uses.any(func(u): return u["id"] == "crane%d" % i))
	await secs(1.0)
	await snap("5_taken")
	var lever: Vector3 = m._spot("crane%d" % i)
	t0 = g.clock
	while g.me.global_position.distance_to(lever) > 1.6 and g.clock - t0 < 15.0:
		var way: PackedVector3Array = g.level.path(g.me.global_position, lever)
		face((way[1] if way.size() > 1 else lever) + Vector3(0, 1.5, 0))
		key("forward", true)
		await physics_frame
	key("forward", false)
	key("use", true)
	await secs(2.4)
	key("use", false)
	ok("E pulls the lever", m._crane[i] == m.PULLED, str(m._crane))
	await snap("6_the_lever")
	await secs(12.0)
	var again: Array = g.foes().filter(func(u): return g.level.on_crane(u.global_position) == i and u.alive)
	ok("nobody has come back up there", m._crew[i].is_empty() and again.is_empty(), "%d" % again.size())
	ok("the other crew waits for you", m._crew[1 - i].size() == 8, str(m._crew[1 - i].size()))
	# down again: does your team come, too?
	g.me.global_position = m._by(door, Vector3(6, 0, 0))
	await secs(45.0)
	var down: int = g.squad().filter(func(u): return u.global_position.y < door.y + 3.0).size()
	ok("your team comes down again with you", down == g.squad().size(), str(g.squad().map(func(u): return u.global_position.snappedf(0.1))))
