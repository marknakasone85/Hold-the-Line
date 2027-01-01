extends SceneTree
## The crowd's soldiers beside the real ones: every kind, every clip, near and far. Pictures, and what 500 of them cost.
##   -s res://scripts/dev/horde_look.gd -- --looks=<folder>        (needs a window; a hidden one will do)
const Look := preload("res://scripts/line/horde_look.gd")
const Soldiers := preload("res://scripts/line/soldier_model.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var st: Node = root.get_node("Settings")
	var out: String = st.arg("looks")
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.88, 1.0)
	env.environment.ambient_light_energy = 0.5
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 2.6, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	fl.mesh = pm
	w.add_child(fl)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 50.0
	cam.current = true
	var t0 := Time.get_ticks_msec()
	var l := Look.new()
	w.add_child(l)
	l.setup(600)
	print("LOOK made in %d ms; triangles near, middle, far: %s" % [Time.get_ticks_msec() - t0, str(Look._made.map(func(q): return q["tris"]))])
	var im: Image = ((Look._made[0]["mat"] as ShaderMaterial).get_shader_parameter("bones") as ImageTexture).get_image()
	var rows := {}
	for c in Look.CLIPS:
		var q: Array = Look.CLIPS[c]
		rows[c] = [snappedf(im.get_pixel(3 * 1 + 1, q[0]).a, 0.01), snappedf(im.get_pixel(3 * 1 + 1, q[0] + q[1] - 1).a, 0.01), snappedf(im.get_pixel(3 * 3 + 2, q[0]).a, 0.01), snappedf(im.get_pixel(3 * 3 + 2, q[0] + q[1] / 2).a, 0.01)]
	print("LOOK hips first, last, a knee first, half-way: ", rows)
	print("%s they really move" % ("PASS" if rows["run"][2] != rows["run"][3] and absf(rows["out"][0] - rows["out"][1]) > 0.5 else "FAIL"))
	# the real ones behind
	var men := []
	for i in Look.KINDS.size():
		var k: Array = Look.KINDS[i]
		var n: Node3D = Soldiers.build(k[0], 0, k[1], k[2])
		w.add_child(n)
		n.position = Vector3(3.9 - i * 1.3, 0, 2.2)
		men.append([n, {"speed": Look.PACE, "move": Vector2(0, 1), "aim": 0.0, "weapon": k[3], "sprint": true}])
	var t := 10.0
	var show := func(clip: String, n: String, secs: float, eye: Vector3, at: Vector3) -> void:
		cam.look_at_from_position(eye, at, Vector3.UP)
		var s := t
		for f in int(secs * 60.0):
			t += 1.0 / 60.0
			for m in men:
				Soldiers.animate(m[0], m[1], 1.0 / 60.0)
			l.begin(cam)
			for i in Look.KINDS.size():
				l.show_one(i, Look.CLIPS[clip], s - i * (0.13 if clip == "run" else 0.0), 1.0, Transform3D(Basis.IDENTITY, Vector3(3.9 - i * 1.3, 0, 0)), 1.0)
			l.done(t)
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("%s/look_%s.jpg" % [out, n], 0.92)
	await show.call("run", "run", 0.8, Vector3(1.5, 1.7, -7.5), Vector3(0, 0.95, 0.8))
	await show.call("run", "run_mid", 0.5, Vector3(1.5, 3.0, -20.0), Vector3(0, 0.95, 0.8))
	await show.call("shoot", "shoot", 0.5, Vector3(1.5, 1.7, -7.5), Vector3(0, 0.95, 0.8))
	await show.call("kneel", "kneel", 0.5, Vector3(1.5, 1.7, -7.5), Vector3(0, 0.95, 0.8))
	await show.call("fall0", "fall_a", 0.4, Vector3(1.5, 1.9, -7.5), Vector3(0, 0.7, 0.8))
	await show.call("fall0", "fall_b", 1.5, Vector3(1.5, 1.9, -7.5), Vector3(0, 0.7, 0.8))
	await show.call("out", "out", 1.5, Vector3(1.5, 1.9, -7.5), Vector3(0, 0.7, 0.8))
	await show.call("fly", "fly", 0.3, Vector3(1.5, 1.9, -7.5), Vector3(0, 0.9, 0.8))
	await show.call("fly", "fly_b", 0.7, Vector3(1.5, 2.5, -9.5), Vector3(0, 0.9, 0.8))
	print("LOOK done")
	st.quit_game()
