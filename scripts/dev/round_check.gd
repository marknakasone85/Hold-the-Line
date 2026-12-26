extends SceneTree
## Do your people find their way round something big that the walking map doesn't know (a parked helicopter, a wreck)? Level 4: soldiers start on one side
## of every parked helicopter and have to get to the other side (the test player went to and fro there for 25 minutes once, with his bomb pack planted):
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/round_check.gd -- --line-hands --profile=test_round --line-level=4 --line-step=2 --no-fx
var bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	change_scene_to_file("res://scenes/line.tscn")
	while current_scene == null or current_scene.get("me") == null:
		await process_frame
	var g := current_scene
	for i in 120:
		await physics_frame
	var m: Node = g.mission
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	m.set_physics_process(false)
	g.me.global_position = m._spot("hole") + Vector3(0, 0.3, 0)
	var all: Array = g.squad()
	var legs := {}
	for s in all:                            # only their legs: their heads want to be somewhere else
		legs[s] = s.brain
		s.brain = null
	var n := 0
	var slow := []
	var sum := 0.0
	var most := 0.0
	for wrecks in [false, true]:
		if wrecks:
			for h in m._parked:
				h["node"].hp = 0.0
				h["node"]._blow_up("test")
			for i in 60:
				await physics_frame
		for h in [m._parked[1], m._parked[5]]:
			var c: Vector3 = h["pos"]
			for a in 4:
				# four soldiers, a bit apart, on one side; the way goes straight through it to the other
				var d := Vector3(cos(a * PI / 2 + 0.3), 0, sin(a * PI / 2 + 0.3))
				var t := {}
				for i in all.size():
					var s: Node = all[i]
					var side := Vector3(-d.z, 0, d.x) * (i - 1.5) * 1.6
					legs[s]._leave_cover()
					legs[s]._stop()
					s.global_position = c + d * 7.5 + side + Vector3(0, 0.2, 0)
					s.velocity = Vector3.ZERO
					legs[s]._stuck_n = 0
					s.set_physics_process(true)
					t[s] = [c - d * 14.0 + side, -1.0]
				for f in 60 * 14:
					for s in t:
						if t[s][1] >= 0.0:
							continue
						legs[s]._go(t[s][0], true)
						legs[s]._steer(1.0 / 60.0)
						if Vector2(s.global_position.x - t[s][0].x, s.global_position.z - t[s][0].z).length() < 2.0:
							t[s][1] = f / 60.0
							s.ctl["move"] = Vector2.ZERO
					if t.values().all(func(q): return q[1] >= 0.0):
						break
					await physics_frame
				for s in t:
					n += 1
					sum += maxf(0.0, t[s][1])
					most = maxf(most, t[s][1])
					if t[s][1] < 0.0:
						bad += 1
						slow.append("%s %s from %d degrees: still at %s" % ["wreck" if wrecks else "helicopter", h["id"], roundi(rad_to_deg(a * PI / 2 + 0.3)), (s.global_position - c).snappedf(0.1)])
	for l in slow:
		print("FAIL ", l)
	print("ROUND: %d ways, %d didn't get there in 14 s, the others took %.1f s on average, %.1f at most" % [n, bad, sum / maxi(1, n - bad), most])
	root.get_node("Settings").quit_game(0 if bad == 0 else 1)
