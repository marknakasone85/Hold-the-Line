extends SceneTree
## Peanut's green string through the minefield (level 4), as a child would use it: whoever walks along it, with the W key, never steps on a
## mine and gets to the hole in the fence. From several places, and for somebody who walks off in the middle.
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/rat_check.gd -- --line-hands --profile=test --no-fx --line-level=4 --line-step=1 --difficulty=easy

var g: Node
var m: Node
var bad := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func ok(what: String, good: bool, more := "") -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", what, more])
	bad += 0 if good else 1


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await physics_frame
	g = current_scene
	m = g.mission
	g.calm = true
	for i in 30:
		await physics_frame
	for start in [[31, 104], [38, 84], [40, 122], [30, 96]]:
		await _walk(start, start[0] == 40)
	print("RAT %d failed" % bad)
	root.get_node("Settings").quit_game(bad)


func _walk(start: Array, strays: bool) -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	for c in m.thread.get_children():
		c.queue_free()
	m.thread.pts.clear()
	m._pull = false
	m._t = 0.0
	m.step = 1
	var me: Node = g.me
	me.hp = me.max_hp
	me.global_position = m._near(m._pt(start)) + Vector3(0, 0.2, 0)
	for k in g.squad().size():          # (the others, too: else they run after you, right across the minefield)
		g.squad()[k].global_position = me.global_position + Vector3(-1.2 - k * 0.7, 0.1, 0.8 * (k % 2))
	m.animal.global_position = m._near(me.global_position + Vector3(1.5, 0, 0))
	var mines: int = g.mines.list.size()
	var t := 0.0
	var laid := -1.0
	var low := 99.0
	var strayed := 0.0
	var pieces := 1
	while t < 110.0 and me.global_position.distance_to(m._spot("hole")) > 4.6 and m.step == 1:
		await physics_frame
		t += 1.0 / 60.0
		if laid < 0.0 and not m.thread.pts.is_empty() and m.thread.pts[-1].size() > 2:
			laid = t
		var to: Vector3 = me.global_position
		if not m.thread.pts.is_empty():
			var row: PackedVector3Array = m.thread.pts[-1]
			var i := 0
			for k in row.size():
				if row[k].distance_to(me.global_position) < row[i].distance_to(me.global_position):
					i = k
			to = row[mini(row.size() - 1, i + 2)]
			if m.animal.global_position.distance_to(m._spot("hole")) < 1.5 and i >= row.size() - 3:
				to = m._spot("hole")
		if strays and t > 9.0 and strayed < 9.0:          # back towards the camp and off to the side, where there are no mines
			strayed += 1.0 / 60.0
			to = m._pt([22, 60])
			if strayed > 8.9:
				pieces = m.thread.pts.size()
		var d: Vector3 = to - me.global_position
		d.y = 0.0
		if d.length() > 0.5:
			g._yaw = atan2(-d.x, -d.z)
			Input.action_press("forward")
		else:
			Input.action_release("forward")
		for q in g.mines.list:
			low = minf(low, Vector2(q["pos"].x - me.global_position.x, q["pos"].z - me.global_position.z).length())
	Input.action_release("forward")
	var where: String = "from %s%s" % [str(start), ", walking off in between" if strays else ""]
	ok("she starts by herself " + where, laid > 0.0 and laid < 8.0, "string after %.1f s" % laid)
	ok("you get to the fence " + where, me.global_position.distance_to(m._spot("hole")) < 5.0 or m.step > 1, "in %.0f s" % t)
	ok("nothing goes off", g.mines.list.size() == mines and me.hp >= me.max_hp, "nearest mine %.1f m, %d of %d mines left, health %d of %d" % [low, g.mines.list.size(), mines, me.hp, me.max_hp])
	ok("never too near one", low > 1.2)
	if strays:
		ok("she comes back and starts a new string from there", m.thread.pts.size() >= 2, "%d pieces" % m.thread.pts.size())
	for row in m.thread.pts:
		for p in row:
			for q in g.mines.list:
				if Vector2(q["pos"].x - p.x, q["pos"].z - p.z).length() < 1.2:
					ok("the string itself stays away from the mines", false, str(g.plan_of(p)))
