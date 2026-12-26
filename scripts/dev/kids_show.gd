extends SceneTree
## What two children didn't understand on 2026-12-26, as pictures (a hidden window will do): the green things, the bomb packs, the rat's path.
##   ... --resolution 1600x900 -s res://scripts/dev/kids_show.gd -- --line-hands --profile=test_kids --line-level=7 --line-step=2 --looks=<folder> [--what=finds,charges,rat]

var g: Node
var m: Node
var out := ""


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func wait(s: float) -> void:
	await create_timer(s).timeout


func snap(n: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.92)
	print("PIC ", n)


func stand(p: Vector3, to: Vector3) -> void:
	g.me.global_position = p + Vector3(0, 0.1, 0)
	g.me.velocity = Vector3.ZERO
	var d := to - (p + Vector3(0, 1.6, 0))
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())


func quiet() -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await process_frame
	g = current_scene
	m = g.mission
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	var what: PackedStringArray = str(st.arg("what", "finds,charges,rat")).split(",")
	await wait(1.0)
	g.calm = true
	if "finds" in what:
		quiet()
		var c: Vector3 = m._spot("clearing")
		var i := 0
		for k in ["ammo", "grenade", "armor", "leaf"]:
			g.finds.add(k, c + Vector3(-1.5 + i * 1.0, 1.0 if k == "leaf" else 0.0, -3.0))
			i += 1
		stand(c, c + Vector3(0, 0.2, -3.0))
		await wait(1.5)
		await snap("finds_near")
		stand(c + Vector3(-1.2, 0, 5.0), c + Vector3(0, 0.2, -3.0))
		await wait(1.0)
		await snap("finds_8m")
		g.me.guns[0]["spare"] = 30
		stand(c + Vector3(-1.5, 0, -2.6), c + Vector3(-0.5, 0.0, -5.0))
		await wait(0.35)
		await snap("finds_on_it")
		g.finds.add("ammo", c + Vector3(0.5, 0, -4.4))
		m.refill(g.me)
		stand(c + Vector3(0.5, 0, -2.2), c + Vector3(0.5, 0.0, -4.4))
		await wait(1.6)
		await snap("finds_full")
	if "charges" in what:
		var d: Array = m.level.spots.get("dozers", [])
		quiet()
		await wait(0.5)
		var n: Node3D = m.level.props["dozers"][0]
		for q in [["right", Vector3(4.6, 0, 1.0)], ["left", Vector3(-3.2, 0, 0.6)], ["front", Vector3(0, 0, -5.0)], ["far", Vector3(9, 0, -9)]]:
			var p: Vector3 = n.transform * (q[1] as Vector3)
			p.y = m.level.ground_at(p.x, p.z)
			stand(p, n.global_position + Vector3(0, 1.0, 0))
			await wait(1.2)
			await snap("dozer_%s" % q[0])
			print("USE from the %s: %s" % [q[0], g.use_now.get("text", "-")])
		m.on_use(g.uses.filter(func(u): return str(u["id"]) == "dozer0")[0])
		m.on_use(g.uses.filter(func(u): return str(u["id"]) == "dozer1")[0])
		await wait(0.6)
		await snap("packs_close")
		var far: Vector3 = n.transform * Vector3(15, 0, -9)
		far.y = m.level.ground_at(far.x, far.z)
		stand(far, n.global_position + Vector3(0, 1.0, 0))
		await wait(0.6)
		await snap("packs_safe")
	if "rat" in what and m.get("_sniff_t") != null:
		quiet()
		m._animal_key()
		for i in 5:
			await wait(4.0)
			var a: Vector3 = m.animal.global_position
			var back: Vector3 = (m._spot("camp") - a).normalized()
			var p: Vector3 = a + back * 9.0
			p.y = m.level.ground_at(p.x, p.z)
			stand(p, a + Vector3(0, 0.4, 0))
			await wait(0.4)
			await snap("rat_%d" % i)
	st.quit_game()
