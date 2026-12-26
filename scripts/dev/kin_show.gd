extends SceneTree
## Flash and his family, side by side:   ... --resolution 1600x800 -s res://scripts/dev/kin_show.gd -- --looks=<folder>
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.50, 0.62, 0.48)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.7, 0.75, 0.8)
	e.environment.ambient_light_energy = 0.7
	w.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.4
	w.add_child(sun)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.global_position = Vector3(0, 0.75, -2.9)
	cam.look_at(Vector3(0, 0.52, 0))
	cam.fov = 42.0
	cam.current = true
	var F: GDScript = load("res://scripts/battle/models_animal_flash.gd")
	var A: GDScript = load("res://scripts/battle/models_animal.gd")
	var all := []
	var i := 0
	for q in [["mama", 1.08], ["flash", 1.0], ["baby", 0.55], ["grandpa", 1.0]]:
		var t := Time.get_ticks_msec()
		var n: Node3D = F.build(q[0])
		print("KIN %s made in %d ms, height %.2f" % [q[0], Time.get_ticks_msec() - t, 0.95 * float(q[1])])
		w.add_child(n)
		n.scale = Vector3.ONE * float(q[1])
		n.position = Vector3(1.35 - i * 0.9, 0, 0)
		all.append(n)
		i += 1
	var out: String = root.get_node("Settings").arg("looks")
	for k in 3:
		for f in 50:
			for n in all:
				A.animate(n, [{}, {"wave": true}, {"reach": 1.0}][k], 1.0 / 30.0)
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("%s/kin_%d.jpg" % [out, k], 0.92)
	root.get_node("Settings").quit_game()
