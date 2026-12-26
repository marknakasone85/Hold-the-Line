extends SceneTree
## Everything the team room sells besides parts for guns: does it do what it says, from the first moment of a level, after starting again, and after a green box?
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/gear_check.gd -- --line-hands --profile=test_gear --kit=rifleman --no-fx
## Starts the level twice: with nothing, and with everything.  (Parts and pistols: parts_check.gd. Buying: shop_clicks.gd.)

var bad := 0
var n := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, yes: bool, more := "") -> void:
	n += 1
	if not yes:
		bad += 1
	print("%s %s %s" % ["PASS" if yes else "FAIL", what, more])


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func press(action: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func tap(action: String) -> void:
	press(action, true)
	await wait(0.07)
	press(action, false)
	await wait(0.07)


func _run() -> void:
	await process_frame
	var st: Node = root.get_node("Settings")
	var pr: Node = root.get_node("Profile")
	var Gear: GDScript = load("res://scripts/line/gear.gd")
	pr.data["line_cash"] = 90000
	pr.data["line_gear"] = {}
	pr.data.erase("line_arms")
	var a: Dictionary = await _level(st)
	for it in Gear.ITEMS:
		for q in (it["cost"] as Array).size():
			ok("buy %s, step %d" % [it["id"], q + 1], Gear.buy(it["id"]))
		ok("%s: no third step" % it["id"], not Gear.buy(it["id"]))
	var b: Dictionary = await _level(st)
	ok("plates: two thirds more armour", absf(b["armor"] / a["armor"] - 1.68) < 0.02, "%.0f and %.0f" % [a["armor"], b["armor"]])
	ok("pockets: a grenade more", b["grenades"] == a["grenades"] + 1, "%d and %d" % [a["grenades"], b["grenades"]])
	ok("pockets: a bomb pack more", b["satchels"] == a["satchels"] + 1, "%d and %d" % [a["satchels"], b["satchels"]])
	ok("pockets: four magazines more", b["spare"] == a["spare"] + 4 * a["mag"], "%d and %d bullets" % [a["spare"], b["spare"]])
	ok("boots: a tenth faster", absf(b["speed"] / a["speed"] - 1.1) < 0.025, "%.2f and %.2f m/s" % [a["speed"], b["speed"]])
	ok("sensor: nothing without it, 34 m with it", a["range"] == 0.0 and b["range"] == 34.0, "%s and %s" % [a["range"], b["range"]])
	ok("drone: only with Pixel", not a["drone"] and b["drone"])
	ok("first aid: helping takes half the time", absf(b["help"] / a["help"] - 0.5) < 0.07, "%.1f s and %.1f s" % [a["help"], b["help"]])
	for x in [["nothing", a], ["everything", b]]:
		ok("with %s: the same again after starting again" % x[0], x[1]["again"] == x[1]["had"], "%s and %s" % [x[1]["had"], x[1]["again"]])
	print("GEAR: %d checks, %d failed" % [n, bad])
	st.quit_game(0 if bad == 0 else 1)


func _has(me: Node) -> Array:
	return [roundi(me.armor), roundi(me.max_armor), me.grenades, me.satchels, me.guns.map(func(s): return [s["id"], int(s["g"]["mag"]), int(s["spare"])])]


func _level(st: Node) -> Dictionary:
	var old := current_scene
	change_scene_to_file("res://scenes/line.tscn")
	while old != null and is_instance_valid(old) or current_scene == null or current_scene.get("me") == null:
		await process_frame
	var g := current_scene
	await wait(1.8)
	await tap("up")
	await wait(0.8)
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	g.mission.set_physics_process(false)
	var me: Node = g.me
	var o := {"armor": me.armor, "grenades": me.grenades, "satchels": me.satchels, "spare": int(me.guns[0]["spare"]), "mag": int(me.guns[0]["g"]["mag"]), "had": _has(me), "range": g.pixel.range_}
	# how fast you run (the best second of three)
	var best := 0.0
	press("forward", true)
	press("sprint", true)
	for i in 180:
		await physics_frame
		best = maxf(best, Vector2(me.velocity.x, me.velocity.z).length())
	press("forward", false)
	press("sprint", false)
	o["speed"] = best
	await wait(0.3)
	# the drone guy
	await tap("line_drone")
	await wait(0.4)
	o["drone"] = g.pixel._up > 0.0
	# helping somebody up
	var s: Node = g.squad()[0]
	s.brain.recall() if s.brain else null
	s.set_physics_process(false)
	s.global_position = me.global_position + Vector3(0.9, 0, 0)
	s._go_down()
	for u in g.squad():
		if u != s:
			u.brain = null                      # nobody else helps
			u.global_position = me.global_position + Vector3(30, 0, 0)
	await wait(0.2)
	press("use", true)
	var t := 0
	while s.downed and t < 60 * 12:
		await physics_frame
		t += 1
	press("use", false)
	o["help"] = t / 60.0
	# used up, shot down, and started again
	for q in me.guns:
		q["spare"] = 0
		q["ammo"] = int(q["g"]["mag"])
	me.grenades = 0
	me.satchels = 0
	me.armor = 0.0
	me._go_down()
	await wait(0.3)
	g.mission.give_up()
	await wait(0.3)
	o["again"] = _has(me)
	return o
