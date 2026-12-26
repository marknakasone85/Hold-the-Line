extends SceneTree
## Every place in a level where a bomb pack goes: does E work from wherever a child walks up to it? (2026-12-26: at the bulldozers it only did at the
## right track.) From 16 sides a soldier's body goes straight at the gold arrow until something is in its way: closer than 5 m E has to work.
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/charge_check.gd -- --line-hands --profile=test --no-fx --line-level=N --line-step=S

var g: Node
var m: Node
var bad := 0
var seen := {}


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func _run() -> void:
	while current_scene == null or current_scene.get("me") == null:
		await physics_frame
	g = current_scene
	m = g.mission
	for i in 90:
		await physics_frame
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	await physics_frame
	var from := int(root.get_node("Settings").arg("line-step", "1"))
	for step in range(from, from + 3):          # (this step, and what the next two ask for)
		if step > from:
			m._skip_to(step)
			await physics_frame
		for u in g.uses.duplicate():
			if u.get("pack", false) and not seen.has(u["id"]):
				seen[u["id"]] = true
				_one(u)
	print("CHARGES level %s: %d places, %d wrong" % [root.get_node("Settings").arg("line-level", "?"), seen.size(), bad])
	root.get_node("Settings").quit_game(1 if bad > 0 else 0)


func _one(u: Dictionary) -> void:
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.5
	var works := 0
	var all := 0
	var no := []
	for i in 16:
		var d := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
		var a: Vector3 = (u["pos"] as Vector3) + d * 11.0
		a = m.level.near(a) if m.level.has_method("near") else a
		var p := a
		var free := PhysicsShapeQueryParameters3D.new()
		free.shape = cap
		free.collision_mask = 1 | 256
		var stop := ""
		for k in 80:                          # small steps, up and down with the ground
			var to: Vector3 = m.use_at(u, p) - p
			to.y = 0.0
			if m.in_reach(u, p) or to.length() < 0.3:
				break
			var q := p + to.normalized() * 0.2
			var gr: Dictionary = g.ground_under(q + Vector3(0, 0.7, 0))
			if gr.is_empty() or absf(gr["position"].y - p.y) > 0.6:
				stop = "a step"
				break
			q.y = gr["position"].y
			free.transform = Transform3D(Basis(), q + Vector3(0, 1.12, 0))
			var hit := space.intersect_shape(free, 1)
			if not hit.is_empty():
				stop = str((hit[0]["collider"] as Node).name)
				break
			p = q
		all += 1
		var left: float = m.use_at(u, p).distance_to(p + Vector3(0, 0.8, 0))
		if m.in_reach(u, p):
			works += 1
		elif left < 5.0 and stop != "a step":          # (further off something else is in the way: a wall, a log. You walk round that)
			no.append("%d deg: %.1f m away (needs %.1f), stopped by %s at %s" % [roundi(i * 22.5), left, float(u["r"]), stop, str(g.plan_of(p).snappedf(0.1))])
	print("%s %-10s %-16s %s: works from %d of %d sides" % ["PASS" if no.is_empty() else "FAIL", u["id"], u["mark"], str(g.plan_of(u["pos"]).snappedf(0.1)), works, all])
	for t in no:
		print("     ", t)
	if not no.is_empty() and u.has("also"):
		print("      its places: ", (u["also"] as Array).map(func(p): return str(g.plan_of(p).snappedf(0.1)) + "/%.1f" % p.y), " pos y %.1f" % u["pos"].y)
	bad += 0 if no.is_empty() else 1
