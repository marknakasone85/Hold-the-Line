extends SceneTree
## What the hundreds at the end cost: their own work every step and every picture (milliseconds), and the whole picture with and without them.
##   -s res://scripts/dev/army_cost.gd -- --line-hands --profile=test_cost --line-level=13 --line-step=6 --difficulty=hard       (a window for the
##   second half; it never takes anybody's keys). Nothing else should be running.
func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.position = Vector2i(-6000, 200)
	_run.call_deferred()


func _process(_dt: float) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return false


func _run() -> void:
	change_scene_to_file("res://scenes/line.tscn")
	var g: Node
	for i in 9000:
		await process_frame
		g = current_scene
		if g and g.get("me") != null and is_instance_valid(g.get("mission")) and g.get("playing"):
			break
	var m: Node = g.mission
	g.me.global_position = m._by(m._spot("pad"))
	g.safe_until[g.me.uid] = g.clock + 9999.0
	while m._phase < 3 or m.film():
		for u in g.foes():
			if m._phase < 3:
				g.fighters.erase(u)
				u.queue_free()
		await physics_frame
	for i in 60 * 6:
		g.me.hp = g.me.max_hp
		await physics_frame
	var h: Node = m._horde
	g.me.global_position = g.level.near(m._spot("pad") + Vector3(-8, 0, -29))
	var w: Dictionary = h.ways[0]
	var d: Vector3 = (h._on(w, float(w["len"]) - 20.0)[0] as Vector3) - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = -0.15
	for i in 20:
		await process_frame
	var t := Time.get_ticks_usec()
	for i in 60:
		h._physics_process(1.0 / 60.0)
	var step := (Time.get_ticks_usec() - t) / 60000.0
	t = Time.get_ticks_usec()
	for i in 60:
		h._process(1.0 / 60.0)
	var pic := (Time.get_ticks_usec() - t) / 60000.0
	t = Time.get_ticks_usec()
	for i in 60:
		h.hit(g.me.eye(), d.normalized(), 200.0)
	var bullet := (Time.get_ticks_usec() - t) / 60000.0
	print("COST %d of them: %.2f ms a step, %.2f ms a picture (%d drawn), %.2f ms a bullet" % [h.n, step, pic, h.look.drawn, bullet])
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var sum := [0.0, 0.0, 0.0]
		for turn in 9:
			var k := turn % 3                    # 0 all of it, 1 they don't move and aren't drawn, 2 drawn, but they don't move
			h.look.visible = k != 1
			h.set_process(k != 1)
			h.set_physics_process(k == 0)
			for i in 6:
				await process_frame
			t = Time.get_ticks_usec()
			for i in 50:
				g.me.hp = g.me.max_hp
				await process_frame
			sum[k] += (Time.get_ticks_usec() - t) / 150000.0
		print("COST a whole picture: %.1f ms with them, %.1f without, %.1f when they only stand there" % sum)
	root.get_node("Settings").quit_game()
