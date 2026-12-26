extends SceneTree
## Pictures of the end of level 7 (rescue.gd), three or four of each scene:
##   ... --resolution 1280x720 -s res://scripts/dev/rescue_show.gd -- --line-hands --profile=test --line-level=7 --line-step=6 --looks=<folder> [--family] [--cuts=2,3]
const AT := [[0.6, 3.0, 6.0], [0.8, 3.0, 5.4], [0.7, 1.9, 3.0, 3.42, 3.8, 5.6], [0.4, 1.6, 3.4, 6.4], [0.8, 3.0, 4.6, 6.9], [1.2, 4.6, 7.4]]


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await physics_frame
	var g := current_scene
	var m: Node = g.mission
	var set_: Node = root.get_node("Settings")
	set_.set("blood", not set_.has_arg("family"))
	var out: String = set_.arg("looks")
	var only: PackedStringArray = str(set_.arg("cuts", "0,1,2,3,4,5")).split(",")
	for i in 40:
		await physics_frame
	m.set_physics_process(false)
	g.playing = false
	m.done = true
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	var f: Node3D = (load("res://scripts/line/rescue.gd") as GDScript).new()
	g.add_child(f)
	m.farewell = f
	g.set_process(false)
	var t0 := Time.get_ticks_msec()
	f.play(g, "", "")
	print("RESCUE made in %d ms at %s" % [Time.get_ticks_msec() - t0, str(g.plan_of(f._c).snappedf(0.1))])
	for c in AT.size():
		for t in AT[c]:
			while f._on and f._cut == c and f._t < float(t):
				f.camera(1.0 / 30.0)
			if str(c) in only:
				await process_frame
				await process_frame
				RenderingServer.force_draw(false)
				root.get_texture().get_image().save_jpg("%s/r_%d_%02d.jpg" % [out, c, int(float(t) * 10.0)], 0.9)
		while f._on and f._cut == c:
			f.camera(1.0 / 30.0)
	print("RESCUE over: %s" % str(not is_instance_valid(f) or not f._on))
	set_.quit_game()
