extends SceneTree
## The eruption at the end of level 13 (volcano.gd) by itself, from wherever you like. What's there at second t is always the same.
##   -s res://scripts/dev/volcano_show.gd -- --line-hands --profile=test_volc --line-level=13 --line-step=6 --looks=<folder> [--at=1,3,6,12] [--from=150,-74,19] [--to=150,300,110] [--fov=54]
## (a window that never takes anybody's keys)
func _initialize() -> void:
	root.unfocusable = true
	root.position = Vector2i(-6000, 200)
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return false


func _v(s: String) -> Vector3:
	var a := s.split(",")
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _run() -> void:
	var st: Node = root.get_node("Settings")
	var out: String = st.arg("looks")
	change_scene_to_file("res://scenes/line.tscn")
	var g: Node
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	g.level.dawn(1.0, 0.05)
	g.level.get_ruins_ready()
	g.playing = false
	g.mission.done = true
	g.hud.visible = false
	for u in g.fighters:
		u.visible = false
	var t0 := Time.get_ticks_msec()
	var v: Node3D = (load("res://scripts/line/volcano.gd") as GDScript).new()
	g.add_child(v)
	v.setup(g)
	print("VOLCANO set up in %d ms" % (Time.get_ticks_msec() - t0))
	var worst := 0
	while not v.ready_():
		t0 = Time.get_ticks_usec()
		v._rows(2)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
	print("VOLCANO the lava: the longest of its steps took %.1f ms" % (worst / 1000.0))
	g.level.ruin_the_rest()
	for i in 200:
		await process_frame
	v.erupt()
	v.set_process(false)
	var W := func(p: Vector3) -> Vector3: return g.level._g.W(p.x, p.y, p.z)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 4000.0
	cam.fov = float(st.arg("fov", "54"))
	cam.look_at_from_position(W.call(_v(st.arg("from", "150,-74,19"))), W.call(_v(st.arg("to", "140,300,110"))), Vector3.UP)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	cam.make_current()
	for s: String in str(st.arg("at", "1,3,6,12")).split(","):
		v.t = float(s)
		v._tell()
		for i in 4:
			await process_frame
			RenderingServer.force_draw(false, 0.016)
		t0 = Time.get_ticks_usec()
		for i in 10:
			RenderingServer.force_draw(false, 0.016)
		root.get_texture().get_image().save_jpg("%s/t%05.1f.jpg" % [out, float(s)], 0.9)
		print("VOLCANO t=%s, a picture takes %.1f ms" % [s, (Time.get_ticks_usec() - t0) / 10000.0])
	st.quit_game()
