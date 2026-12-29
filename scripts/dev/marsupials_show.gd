extends SceneTree
## The quokkas and their neighbours (koala, wombat, little kangaroo) side by side, from the front and from the side, sitting, hopping, happy.
##   godot --path . --resolution 1600x900 -s res://scripts/dev/marsupials_show.gd -- --looks=<folder>       (a hidden window will do)
const Animals := preload("res://scripts/battle/models_animal.gd")
const Quokka := preload("res://scripts/battle/models_animal_quokka.gd")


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
	env.environment.background_color = Color(0.55, 0.68, 0.80)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.88, 1.0)
	env.environment.ambient_light_energy = 0.6
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 2.7, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.62, 0.60, 0.55)
	fl.material_override = fm
	w.add_child(fl)
	var list := []
	for v in 5:
		var n: Node3D = Quokka.build(v)
		w.add_child(n)
		n.position = Vector3(1.5 - v * 0.62, 0, 0)
		list.append(n)
	var roo: Node3D = Animals.build("kangaroo", 0)
	w.add_child(roo)
	roo.scale = Vector3.ONE * 0.55
	roo.position = Vector3(-1.85, 0, 0)
	list.append(roo)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 34.0
	cam.current = true
	var poses := [["sit", {"speed": 0.0, "sit": true}, Vector3(-0.2, 0.75, -4.6)], ["side", {"speed": 0.0, "sit": false}, Vector3(-3.6, 0.9, -3.0)], ["hop", {"speed": 2.6}, Vector3(-3.2, 0.7, -3.4)], ["happy", {"speed": 0.0, "sit": true, "happy": 1.0}, Vector3(-0.2, 0.75, -4.6)],
		["close", {"speed": 0.0, "sit": true}, Vector3(-0.72, 0.42, -1.75)]]
	for p in poses:
		cam.position = p[2]
		cam.look_at(Vector3(-0.2, 0.30, 0) if p[0] != "close" else Vector3(-0.72, 0.36, 0))
		for i in 50:
			for n in list:
				Animals.animate(n, p[1], 1.0 / 60.0)
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("%s/m_%s.jpg" % [out, p[0]], 0.9)
	print("MARSUPIALS done")
	st.quit_game()
