extends SceneTree
## Bullet marks on boards of every material: -s res://scripts/dev/scars_show.gd -- --profile=test --looks=<folder>        (needs a window; hidden will do)
## With a level: --line-hands --line-level=1 --line-step=3 --shoot : real bullets from real guns at what's in front of you.
const BOARDS := [["stone", Color(0.72, 0.68, 0.60)], ["concrete", Color(0.42, 0.41, 0.39)], ["metal", Color(0.16, 0.24, 0.20)], ["armour", Color(0.26, 0.26, 0.22)], ["wood", Color(0.34, 0.22, 0.13)],
	["sand", Color(0.70, 0.58, 0.40)], ["cloth", Color(0.46, 0.40, 0.29)], ["snow", Color(0.86, 0.89, 0.94)], ["ice", Color(0.36, 0.48, 0.56)]]
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func snap(n: String) -> void:
	for i in 3:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _run() -> void:
	var st: Node = root.get_node("Settings")
	out = st.arg("looks")
	if st.has_arg("shoot"):
		await _shoot(st)
		return
	if st.has_arg("cars"):
		await _cars()
		return
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = load("res://scripts/line/town_light.gd").environment(1)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.65, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	w.add_child(sun)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.current = true
	var s: Node3D = load("res://scripts/line/scars.gd").new()
	w.add_child(s)
	s.build(600)
	for m in [s._mat, s._own_mat]:
		m.set_shader_parameter("sun", sun.global_basis.z)
	for i in BOARDS.size():
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 1.15, 0.1)
		b.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = BOARDS[i][1]
		mt.roughness = 0.85
		b.material_override = mt
		w.add_child(b)
		var at := Vector3((i % 3) * 1.25 - 1.25, 2.5 - (i / 3) * 1.25, 0)
		b.position = at
		seed(4 + i)
		var j := 0
		for q: Array in [[36.0, -0.36, 0.34], [36.0, 0.0, 0.36], [36.0, 0.34, 0.30], [30.0, -0.38, -0.02], [140.0, 0.02, -0.02], [62.0, 0.38, -0.05], [17.0, -0.40, -0.36], [17.0, -0.27, -0.42], [17.0, -0.33, -0.27]]:
			s.hit(null, at + Vector3(q[1], q[2], 0.05), Vector3(0, 0, 1), Vector3(0, 0, -1), q[0], "metal" if BOARDS[i][0] == "armour" else BOARDS[i][0], BOARDS[i][0] == "armour")
			j += 1
		s.hit(null, at + Vector3(0.05, -0.36, 0.05), Vector3(0, 0, 1), Vector3(1, -0.1, -0.35).normalized(), 36.0, "metal" if BOARDS[i][0] == "armour" else BOARDS[i][0], BOARDS[i][0] == "armour")
	cam.position = Vector3(0, 1.25, 4.6)
	cam.fov = 46
	await snap("boards")
	for i in BOARDS.size():
		cam.position = Vector3((i % 3) * 1.25 - 1.25, 2.5 - (i / 3) * 1.25, 1.35)
		cam.fov = 48
		await snap("near_%d_%s" % [i, BOARDS[i][0]])
	cam.position = Vector3(0, 1.25, 12.0)
	await snap("far")
	st.quit_game()


## --cars (level 1): a truck and the armoured car, shot at, then driven a bit further and turned: the dents must have gone with them. A thin sheet
## from both sides, and a grenade in a corner.
func _cars() -> void:
	var st: Node = root.get_node("Settings")
	change_scene_to_file("res://scenes/line.tscn")
	var g: Node = null
	for i in 6000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	g.hud.visible = false
	for u in g.fighters.duplicate():
		if u != g.me:
			g.fighters.erase(u)
			u.queue_free()
	var m: Node = g.mission
	m.set_physics_process(false)
	var road: Array = g.level_plan["trucks"].values()[0]
	m._car(road)
	var bad := 0
	var car: Node3D = g.hulls[-1]
	var truck: Node3D = m._truck(g.level_plan["trucks"].keys()[0], 2, Vector3.ZERO)
	for c in [car, truck]:
		c.set_physics_process(false)
		c.set_process(false)
		c.hp = 99999.0
	var at: Vector3 = g.me.global_position + Vector3(0, 60, 0)          # high up in the air, nothing in the way
	g.me.set_physics_process(false)
	g.view.visible = false
	var i := 0
	for c in [car, truck]:
		c.global_position = at + Vector3(i * 14.0, 0, 0)
		c.rotation = Vector3.ZERO
		await physics_frame
		await physics_frame
		seed(8)
		var from: Vector3 = c.global_position + Vector3(9.0, 1.7, -2.0)
		var gun := {"id": "rifle", "g": load("res://scripts/line/guns.gd").GUNS["rifle"], "ammo": 999, "spare": 0}
		for k in 40:
			var to: Vector3 = c.global_position + Vector3(0, randf_range(0.6, 2.2), randf_range(-2.8, 2.6))
			g.shots._bullet(g.me, gun, from, (to - from).normalized(), from, false)
		var name_: String = ["car", "truck"][i]
		var n := 0
		for b in c.find_children("*", "MeshInstance3D", true, false):
			if b.mesh == g.scars._own_box:
				n += 1
		print("%s %s has %d marks of its own" % ["PASS" if n > 20 else "FAIL", name_, n])
		bad += 0 if n > 20 else 1
		for k in 420:
			await physics_frame
		g.set_process(false)
		g.cam.fov = 50.0
		g.cam.global_position = c.global_position + Vector3(5.2, 1.9, -1.6)
		g.cam.look_at(c.global_position + Vector3(0, 1.3, -0.2), Vector3.UP)
		g.view.visible = false
		await snap("%s_1" % name_)
		var with := root.get_texture().get_image()
		for b in c.find_children("*", "MeshInstance3D", true, false):
			if b.mesh == g.scars._own_box:
				b.visible = false
		await snap("%s_without" % name_)
		var without := root.get_texture().get_image()
		for b in c.find_children("*", "MeshInstance3D", true, false):
			if b.mesh == g.scars._own_box:
				b.visible = true
		var differs := 0
		for y in range(0, with.get_height(), 2):
			for x in range(0, with.get_width(), 2):
				var a := with.get_pixel(x, y)
				var b := without.get_pixel(x, y)
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.08:
					differs += 1
		print("%s you can see them (%d points differ)" % ["PASS" if differs > 150 else "FAIL", differs])
		bad += 0 if differs > 150 else 1
		c.rotation.y = 0.45
		c.global_position += Vector3(0.6, 0, 1.0)
		await snap("%s_2" % name_)
		i += 1
	# a sheet of metal, from in front and from behind
	var sheet := StaticBody3D.new()
	sheet.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.0, 2.0, 0.04)
	cs.shape = bx
	sheet.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.32, 0.12, 0.08)
	mi.material_override = mt
	sheet.add_child(mi)
	g.add_child(sheet)
	sheet.global_position = at + Vector3(0, 0, 30)
	await physics_frame
	await physics_frame
	var gun2 := {"id": "rifle", "g": load("res://scripts/line/guns.gd").GUNS["rifle"], "ammo": 999, "spare": 0}
	for k in 14:
		var from: Vector3 = sheet.global_position + Vector3(0.2, 0.1, 5)
		var to: Vector3 = sheet.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), 0)
		g.shots._bullet(g.me, gun2, from, (to - from).normalized(), from, false)
	for k in 420:
		await physics_frame
	g.view.visible = false
	for side: float in [1.0, -1.0]:
		g.cam.global_position = sheet.global_position + Vector3(0.6, 0.2, 2.2 * side)
		g.cam.look_at(sheet.global_position, Vector3.UP)
		await snap("sheet_%s" % ("front" if side > 0.0 else "back"))
	# a grenade by a wall
	var lv: Node = g.level
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	for tries in 4000:
		var p: Vector3 = lv.near(lv.covers[randi() % lv.covers.size()]["pos"] + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))) + Vector3(0, 0.2, 0)
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), p + Vector3(0, 0.8, 0) + d * 2.0, 1))
		if h.is_empty() or absf(d.dot(h["normal"])) < 0.9 or not space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1, 0), p + Vector3(0, 1, 0) - d * 5.0, 1)).is_empty() or lv.floor_of(p) >= 0:
			continue
		g.cam.global_position = p - d * 4.0 + Vector3(0, 1.6, 0)
		g.cam.look_at(p + d + Vector3(0, 0.6, 0), Vector3.UP)
		var before: int = g.scars.laid
		g.shots.explode(p, 190.0, 6.5, g.me, 1)
		for k in 500:
			await physics_frame
		print("%s a grenade leaves %d marks" % ["PASS" if g.scars.laid > before + 5 else "FAIL", g.scars.laid - before])
		bad += 0 if g.scars.laid > before + 5 else 1
		g.view.visible = false
		await snap("grenade")
		break
	print("SCARS cars done, %d wrong" % bad)
	st.quit_game()


## Walk up to walls of every kind round the start of a step, hold the fire key, and take a picture; then the same from the other side.
func _shoot(st: Node) -> void:
	change_scene_to_file("res://scenes/line.tscn")
	var g: Node = null
	for i in 6000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	for i in 30:
		await physics_frame
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	for u in g.squad():
		u.global_position += Vector3(0, -60, 0)
		u.set_physics_process(false)
	g.hud.visible = false
	var n: int = g.level_info["n"]
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var found := {}
	var want: PackedStringArray = st.arg("kinds", "stone,metal,wood,sand,concrete,snow").split(",")
	seed(int(st.arg("seed", "3")))
	var lv: Node = g.level
	for tries in 9000:
		if found.size() >= want.size() * int(st.arg("each", "1")):
			break
		var p: Vector3 = lv.covers[randi() % lv.covers.size()]["pos"] + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		p = lv.near(p)
		var eye := p + Vector3(0, 1.6, 0)
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
		d.y = randf_range(-0.25, 0.05) if randf() < 0.75 else -0.9
		d = d.normalized()
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + d * 4.0, 1 | 256 | 512))
		if h.is_empty() or eye.distance_to(h["position"]) < 1.6 or absf(d.dot(h["normal"])) < 0.7:
			continue
		var k := str((h["collider"] as Object).get_meta("surface", "stone"))
		if not k in want or found.has(k + "0") and (int(st.arg("each", "1")) < 2 or found.has(k + "1")):
			continue
		var nm := k + ("1" if found.has(k + "0") else "0")
		found[nm] = true
		g.me.global_position = p + Vector3(0, 0.05, 0)
		g.me.velocity = Vector3.ZERO
		g._yaw = atan2(-d.x, -d.z)
		g._pitch = asin(d.y)
		for i in 25:
			await physics_frame
		var before: int = g.scars.laid
		_key("fire", true)
		for i in 52:
			g._yaw += 0.0016 * sin(i * 0.8)
			await physics_frame
		_key("fire", false)
		_key("reload", true)
		_key("reload", false)
		for i in 150:
			await physics_frame
		g.view.visible = false
		g.set_process(false)
		g.cam.global_position = (h["position"] as Vector3) - d * 1.5
		g.cam.look_at(h["position"], Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD)
		g.cam.fov = 50.0
		await snap("l%d_%s" % [n, nm])
		g.set_process(true)
		print("SCARS %s: %d marks at %s" % [nm, g.scars.laid - before, str(h["position"])])
	print("SCARS done, %d kinds of %d" % [found.size(), want.size()])
	st.quit_game()


func _key(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)
