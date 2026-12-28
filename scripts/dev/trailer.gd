extends SceneTree
## Films the scenes of the trailer, one after another, in movie mode (silent for the room, a hidden window will do):
##   open -g -j -n -W -a /Applications/Godot.app --args --path <a copy of the project> --write-movie <x.avi> --fixed-fps 60 -s res://scripts/dev/trailer.gd -- \
##       --line-hands --family --profile=test_film --quality=2 --render-scale=1 --tts-volume=0 --line-level=N --shots=a,b [--tall]
## The picture's size is the project's viewport size. Prints "ROLL <name> <first frame>" and "CUT <name> <last frame>" for the cutting room.

const Soldiers := preload("res://scripts/line/soldier_model.gd")
const Animals := preload("res://scripts/battle/models_animal.gd")
var FPS := 60.0
var DT := 1.0 / 60.0

var g: Node
var m: Node
var b: Node
var S: Node
var cam: Camera3D
var tall := false
var tallk := 1.3          # upright: the angle is across the picture, and two people have to fit into it
var frame := 0
var held: Array = []          # soldiers who stand there and wonder
var cast: Array = []          # stand-ins: [node, st, speed, soldier?]


func _initialize() -> void:
	process_frame.connect(func() -> void:
		frame += 1
		for u in held:
			if is_instance_valid(u) and u.alive and u.brain:
				u.brain.puzzled(0.4)
		if not DisplayServer.window_can_draw():
			RenderingServer.force_draw(false, DT * Engine.time_scale))
	change_scene_to_file.call_deferred("res://scenes/line.tscn")
	_run.call_deferred()


func _run() -> void:
	S = root.get_node("Settings")
	S.set("radio_english", false)
	root.get_node("Sfx").set_music_volume(0.0)
	S.set("music_volume", 0.0)
	tall = S.has_arg("tall")
	FPS = float(S.arg("film-fps", "60"))
	DT = 1.0 / FPS
	while current_scene == null or current_scene.get("me") == null:
		await process_frame
	g = current_scene
	m = g.mission
	b = m.get("beast")
	if g.fx:
		g.fx.full_detail = true
	g.hud.visible = false
	cam = Camera3D.new()
	cam.far = 4000.0
	g.add_child(cam)
	for c in [cam, g.cam]:
		if tall:
			c.keep_aspect = Camera3D.KEEP_WIDTH
	for i in 30:
		await process_frame
	for n in S.arg("shots", "").split(",", false):
		await call("s_" + n)
		clear_cast()
	print("FILMED %d frames" % frame)
	S.quit_game()


# ---------------------------------------------------------------- tools
func wait(s: float) -> void:
	for i in int(s * FPS):
		await process_frame
		_cast_moves()


## Runs for `secs` and calls each(t, 0..1) every frame.
func roll(nm: String, secs: float, each := Callable()) -> void:
	print("ROLL %s %d" % [nm, frame])
	var n := int(secs * FPS)
	for i in n:
		if each.is_valid():
			each.call(i * DT, float(i) / n)
		_cast_moves()
		await process_frame
	print("CUT %s %d" % [nm, frame])


func at(x: float, y: float, up := 0.0) -> Vector3:
	return m.at(x, y) + Vector3(0, up, 0)


func ground(p: Vector3) -> Vector3:
	var h: Dictionary = g.ground_under(p + Vector3(0, 0.9, 0))
	return h["position"] if not h.is_empty() else p


func mine() -> void:                       # my own camera, without you in the way
	cam.current = true
	g.view.visible = false
	g.view.process_mode = Node.PROCESS_MODE_DISABLED


func theirs() -> void:                     # the game's camera
	g.cam.current = true


func nobody() -> void:
	for u in g.foes():
		g.fighters.erase(u)
		u.queue_free()
	m._coming.clear()
	m._groups.clear()


func hide_us() -> void:
	for u in [g.me] + g.squad():
		u.visible = false
	if is_instance_valid(m.animal):
		m.animal.visible = false


func stage() -> void:                      # nothing happens by itself here
	m.set_physics_process(false)
	g.playing = false
	nobody()
	hide_us()
	mine()


func soldier(body: String, p: Vector3, deg: float, st: Dictionary, v := 0.0, medic := false) -> Array:
	var cloth := str(g.level_info.get("cloth", "desert"))
	var n: Node3D = Soldiers.build(body, 1, "medic:" + cloth if medic else cloth, 0)
	g.add_child(n)
	n.global_position = ground(p)
	n.rotation.y = -deg_to_rad(deg)
	var s := {"speed": v, "aim": 0.0, "weapon": "rifle", "move": Vector2(0, 1), "crouch": 0.0}
	s.merge(st, true)
	cast.append([n, s, v, true])
	return cast[-1]


func pet(kind: String, variant: int, p: Vector3, deg: float, st: Dictionary, v := 0.0) -> Array:
	var n: Node3D = Animals.build(kind, variant)
	g.add_child(n)
	n.global_position = ground(p)
	n.rotation.y = -deg_to_rad(deg)
	var s := {"speed": v}
	s.merge(st, true)
	cast.append([n, s, v, false])
	return cast[-1]


func _cast_moves() -> void:
	for c in cast:
		var n: Node3D = c[0]
		if not is_instance_valid(n):
			continue
		if c[2] > 0.0:
			var p := n.global_position - n.global_basis.z * float(c[2]) * DT * Engine.time_scale
			n.global_position = p.lerp(ground(p), 0.25)
		c[1]["speed"] = c[2]
		if c[3]:
			Soldiers.animate(n, c[1], DT * Engine.time_scale)
		else:
			Animals.animate(n, c[1], DT * Engine.time_scale)


func hold(u: Node) -> void:
	held.append(u)


func clear_cast() -> void:
	held.clear()
	for c in cast:
		if is_instance_valid(c[0]):
			c[0].queue_free()
	cast.clear()
	Engine.time_scale = 1.0


func look(from: Vector3, to: Vector3, fov: float) -> void:
	cam.look_at_from_position(from, to, Vector3.UP)
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) * (tallk if tall else 1.0)))


func bang(p: Vector3, size: float, kind := "he") -> void:
	g.fx.explosion(p, Vector3.UP, size, kind)
	root.get_node("Sfx").play3d("explosion_big" if size > 2.0 else "explosion", p) if root.get_node("Sfx").has_method("play3d") else null


# ---------------------------------------------------------------- level 1: the hook
const TEAM := [["heavy", 0.75, 0.0], ["medic", -0.85, -0.5], ["sniper", 2.3, -1.2], ["engineer", -2.4, -1.5]]          # [who, to the side, behind]

## The fire team comes along the quay with the sun in their faces.
func s_team() -> void:
	stage()
	await wait(0.2)
	var x := float(S.arg("tx", "120"))
	var y := float(S.arg("ty", "56"))
	var k := 0
	for q in ([["heavy", 0.5, 0.0], ["medic", -0.55, -0.4], ["sniper", 1.45, -1.3], ["engineer", -1.5, -1.5]] if tall else TEAM):
		var kit: Dictionary = (load("res://scripts/line/guns.gd") as GDScript).KIT[q[0]]
		var c := soldier(str(kit["body"]), at(x + q[2], y + q[1]), 90.0, {"aim": 0.0}, 1.75, q[0] == "medic")
		for i in k * 17:
			Soldiers.animate(c[0], c[1], 1.0 / 60.0)          # not in step
		k += 1
	await wait(0.8)
	var said := [false, false]
	await roll("team", 3.2, func(t: float, k2: float) -> void:
		look(at(x + 8.6 - 0.6 * k2, y - 0.5, 0.55), at(x + 1.75 * t, y, 1.25), 38.0) if not tall else look(at(x + 6.3 + 1.25 * t, y - 0.3, 0.6), at(x + 1.75 * t, y, 1.35), 35.0)
		if t > 0.7 and not said[0]:
			said[0] = true
			bang(at(x - 18, y + 4), 3.0)
		if t > 1.6 and not said[1]:
			said[1] = true
			bang(at(x - 13, y - 9), 2.4, "he"))


## And a donkey. He doesn't mind.
func s_donkey() -> void:
	stage()
	tallk = 0.95
	await wait(0.2)
	var x := float(S.arg("tx", "120"))
	var y := float(S.arg("ty", "56"))
	var d := pet("barnaby", 1, at(x, y), 90.0, {"carry": true, "bags": true, "chew": true}, 0.0)
	await wait(0.8)
	var did := [false]
	await roll("donkey", 3.4, func(t: float, k: float) -> void:
		look(at(x + 3.3 - 0.35 * k, y - 0.5, 0.95), at(x - 0.2, y + 0.1, 1.0), 40.0)
		if t > 0.9 and not did[0]:
			did[0] = true
			bang(at(x - 14, y + 3.5), 3.4)
		d[1]["alert"] = t > 2.1)


## The bombs at the gate, seen from the road.
func s_gate() -> void:
	theirs()
	m._skip_to(5)
	await wait(0.3)
	nobody()
	g.hud.visible = false
	g.calm = true
	var p: Vector3 = m._spot("gate") if m.level.spots.has("gate") else m.animal.global_position
	print("GATE spots: ", m.level.spots.keys())
	print("GATE at ", p, " plan ", g.plan_of(p))


# ---------------------------------------------------------------- the monsters: their own entrances, filmed by the game
func hunt_start(secs := 1.2) -> void:
	theirs()
	await wait(secs)
	m._film_all = 9.0
	m.skip_film()
	await wait(0.3)
	g.hud.visible = false


func me_at(x: float, y: float, to: Vector3) -> void:
	var u: Node = g.me
	u.global_position = m.level.near(m.at(x, y)) + Vector3(0, 0.1, 0)
	u.velocity = Vector3.ZERO
	var d: Vector3 = to - u.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())


func s_lizard() -> void:
	await hunt_start()
	m._told["run"] = true
	me_at(124, 130.5, b.eye())
	await wait(0.8)
	m._wake()
	await roll("lizard", 6.4)


func s_ape() -> void:
	await hunt_start()
	me_at(64.5, 83, b.global_position + Vector3(0, 3, 0))
	await wait(0.5)
	m._meet_him()
	await roll("ape", 6.0)


func s_golem() -> void:
	await hunt_start()
	me_at(72, 47.5, b.global_position + Vector3(0, 2, 0))
	m._told["stop"] = true
	m._told["tracks"] = true
	await wait(0.6)
	m._meet_him()
	await roll("golem", 6.5)


func s_worm() -> void:
	await hunt_start()
	me_at(259.0, 11.5, m.at(262, 20))
	await wait(0.6)
	m._meet_it()
	await roll("worm", 6.6)


func s_snake() -> void:
	await hunt_start()
	me_at(54.0, 79.0, m.at(58, 90))
	await wait(0.6)
	m._meet_him()
	await roll("snake", 8.5)


func s_moth() -> void:
	await hunt_start()
	var l: Node = m.lamps[0]
	me_at(g.plan_of(l.global_position).x + 6.0, g.plan_of(l.global_position).y - 7.0, l.global_position + Vector3(0, 5, 0))
	await wait(0.5)
	m._meet_it(l)
	await roll("moth", 9.0)


func s_crane() -> void:
	await hunt_start()
	me_at(207, 187, m._pile_top)
	m._told["pile"] = true
	await wait(0.6)
	m._meet_it()
	await roll("crane", 12.5)


func s_dragon() -> void:
	await hunt_start()
	me_at(172, 11, m.at(164, 40))
	m._told["sh1"] = true
	m._told["sh2"] = true
	await wait(0.6)
	m._meet_her()
	await roll("dragon", 10.6)


# ---------------------------------------------------------------- the animals at work
func stand(p: Vector3, to: Vector3) -> void:
	g.me.global_position = p + Vector3(0, 0.15, 0)
	g.me.velocity = Vector3.ZERO
	var d: Vector3 = to - g.me.eye()
	g._yaw = atan2(-d.x, -d.z)
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())


func somebody(far: float, side := 0.0) -> Node:
	for a in 24:
		var q: Vector3 = g.me.global_position + Vector3(sin(a * TAU / 24.0), 0, cos(a * TAU / 24.0)) * far
		if m.level.has_method("near"):
			q = m.level.near(q)
		if absf(q.y - g.me.global_position.y) > 0.8 or q.distance_to(g.me.global_position) < far * 0.7 or not g.clear_line(g.me.eye(), q + Vector3(0, 1.2, 0)) or not g.clear_line(q + Vector3(0, 1.2, 0), q + Vector3(0, 7.0, 0)):
			continue
		if (m.level.path(g.me.global_position, q) as PackedVector3Array).size() < 2:
			continue
		return m._put("e_rifle", "guard", q + Vector3(side, 0, 0), g.me.global_position - q)
	return null


func key(what: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = what
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.06)


## An animal does its job, and the game's own camera watches.
func job(nm: String, secs := 5.5) -> void:
	var h: Node = g.hud.helper
	await key("animal")
	for i in int(FPS * 40):
		if h.filming() or m.film():
			break
		await process_frame
	await roll(nm, secs)


func safe() -> void:
	theirs()
	g.playing = true
	g.calm = true
	g.safe_until[g.me.uid] = g.clock + 900.0


## Close by, from the side: `beast` comes up to `who` and does what it does. The camera stands where nothing is in the way.
func close(nm: String, secs: float, beast: Node3D, who: Node3D, o := {}) -> void:
	mine()
	var d: Vector3 = who.global_position - beast.global_position
	d.y = 0.0
	d = d.normalized()
	var far := float(o.get("far", 4.2))
	var best := Vector3.INF
	var bk := -1.0
	var where: Vector3 = who.global_position
	for k: float in [1.0, -1.0]:
		var side := d.cross(Vector3.UP) * k
		var p: Vector3 = where + side * far + d * float(o.get("ahead", -0.6)) + Vector3(0, float(o.get("up", 1.0)), 0)
		var h: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(where + Vector3(0, 1.0, 0), p, 1))
		var free: float = far if h.is_empty() else (where + Vector3(0, 1, 0)).distance_to(h["position"])
		if float(o.get("side", 0.0)) == k:
			free += 100.0
		if free > bk + 0.2:
			bk = free
			best = p if h.is_empty() else (where + Vector3(0, 1, 0)).lerp(h["position"], 0.9)
	var lean := float(o.get("lean", 0.35))
	var mid0 := [where.lerp(beast.global_position, lean * 0.7)]          # (in a list: a lambda can't change a plain variable outside)
	if tall and o.has("behind"):          # upright: over its shoulder, so that both of them fit
		var q: Array = o["behind"]          # [how far behind it, to the side, how high, look how high]
		var at_ := [beast.global_position]
		var sd := d.cross(Vector3.UP)
		await roll(nm, secs, func(_t: float, k: float) -> void:
			at_[0] = (at_[0] as Vector3).lerp(beast.global_position, minf(1.0, DT * 7.0))
			var to_: Vector3 = (who.global_position if is_instance_valid(who) else where) + Vector3(0, float(q[3]), 0)
			look(at_[0] - d * (float(q[0]) - 0.3 * k) + sd * float(q[1]) + Vector3(0, float(q[2]), 0), to_, 40.0))
		return
	await roll(nm, secs, func(t: float, k: float) -> void:
		var b_: Vector3 = beast.global_position if is_instance_valid(beast) else where
		var here: Vector3 = who.global_position if o.has("follow") and is_instance_valid(who) else where
		var mid := here.lerp(b_, lean if b_.distance_to(here) < 5.0 else lean * 0.8)
		mid0[0] = (mid0[0] as Vector3).lerp(mid, minf(1.0, DT * 5.0))
		look(best + (mid0[0] - best) * 0.08 * k, mid0[0] + Vector3(0, float(o.get("eye", 0.95)), 0), float(o.get("fov", 46.0)) - 3.0 * k))


func s_kick() -> void:           # level 9, step 2
	m._skip_to(2)
	await wait(0.3)
	safe()
	nobody()
	stand(m._by(m._spot("quay")), m.animal.global_position)
	await wait(0.3)
	var u := somebody(15.0)
	hold(u)
	u.rotation.y += PI * 0.5
	await wait(0.4)
	m.animal.global_position = m._by(g.me.global_position)
	m._go_and_kick(u)
	g.me.visible = false
	for w in g.squad():
		w.visible = false
	for i in 400:
		if m.animal.global_position.distance_to(u.global_position) < 7.5:
			break
		await process_frame
	print("KICK from ", m.animal.global_position, " to ", u.global_position)
	await close("kick", 3.4, m.animal, u, {"far": 5.0, "up": 0.6, "ahead": 1.0, "lean": 0.3, "eye": 0.95, "fov": 42.0})


func s_spit() -> void:           # level 8, step 2;   level 12: the polar bear
	m._skip_to(2)
	await wait(0.3)
	safe()
	nobody()
	await wait(0.3)
	var eight: bool = int(g.level_info["n"]) == 8
	stand(m._by(m._spot("ramp" if eight else "fence")), m.animal.global_position)
	var u := somebody(18.0)
	hold(u)
	if not eight:
		somebody(20.0, 1.5)
	await wait(0.4)
	stand(g.me.global_position, u.global_position + Vector3(0, 1.1, 0))
	await wait(0.2)
	await key("animal")
	for i in 900:
		if m.animal.global_position.distance_to(u.global_position) < (6.5 if eight else 9.0):
			break
		await process_frame
	if not eight:
		held.clear()
	await close("spit" if eight else "bear", 4.4, m.animal, u, {"far": 5.0, "up": 1.5, "lean": 0.5, "ahead": -2.4, "eye": 1.0, "fov": 46.0, "behind": [2.7, 1.25, 1.75, 1.25]} if eight else {"far": 6.0, "up": 1.0, "lean": 0.55, "ahead": -1.0, "eye": 1.1, "fov": 52.0})


func s_push() -> void:           # level 10: the elephant and a truck
	m._skip_to(3)
	await wait(0.3)
	safe()
	nobody()
	m._truck("west", 1, m._spot("west"))
	var truck: Node = null
	for i in 160:
		for q in g.hulls:
			if is_instance_valid(q) and q.global_position.distance_to(m._spot("west")) < 55.0 and q.get("kit_id") == "e_truck":
				truck = q
		if truck:
			break
		await wait(0.25)
	for i in 60:
		if not is_instance_valid(truck):
			print("TRUCK gone")
			return
		if truck.speed < 1.0 or truck.global_position.distance_to(m._spot("west")) < 14.0:
			break
		await wait(0.1)
	for u in g.foes():
		if u != truck:
			g.fighters.erase(u)
			u.queue_free()
	print("TRUCK at ", g.plan_of(truck.global_position), " lotus ", g.plan_of(m.animal.global_position))
	stand(m._by(truck.global_position + truck.global_basis.x * 13.0), truck.global_position + Vector3(0, 1.2, 0))
	g.me.visible = false
	for u in g.squad():
		u.visible = false
	await wait(0.3)
	await key("animal")
	for i in 1200:
		if m.animal.global_position.distance_to(truck.global_position) < 11.0:
			break
		await process_frame
	await close("push", 5.5, m.animal, truck, {"far": 9.5, "up": 1.6, "lean": 0.42, "ahead": -2.5, "eye": 1.6, "fov": 58.0, "follow": true})


func s_slap() -> void:           # Flash, in the square of level 1, in the sun
	m._skip_to(4)
	m.set_physics_process(false)
	await wait(0.3)
	safe()
	nobody()
	g.me.visible = false
	for u in g.squad():
		u.visible = false
	stand(at(131, 114), at(131, 121))
	var f: Node3D = (load("res://scripts/line/sloth.gd") as GDScript).new()
	g.add_child(f)
	f.setup(g, m.at(129.5, 116.5))
	var foe: Node = m._put("e_armor", "guard", m.at(131, 121.5), Vector3(0.6, 0, 1))
	hold(foe)
	await wait(0.8)
	print("SLAP ", f.order({"kind": "soldier", "ref": foe, "pos": foe.global_position}))
	f.watch(foe)
	mine()
	for i in 900:
		if f.job == "tiptoe":
			break
		await process_frame
	var fd: Vector3 = (foe.global_position - f.node.global_position) * Vector3(1, 0, 1)
	fd = fd.normalized()
	var fat := [f.node.global_position]
	await roll("slap", 5.4, func(t: float, _k: float) -> void:
		if tall:          # low behind him: a small sloth, and a very big soldier
			fat[0] = (fat[0] as Vector3).lerp(f.node.global_position, minf(1.0, DT * 6.0))
			look(fat[0] - fd * 1.9 + fd.cross(Vector3.UP) * 0.85 + Vector3(0, 0.8, 0), m.at(131, 121.5) * Vector3(1, 0, 1) + Vector3(0, fat[0].y + 0.95, 0), 44.0)
			return
		f.camera(DT)
		cam.global_transform = g.cam.global_transform
		cam.fov = g.cam.fov * (1.0 if tall else 0.74))
	f.queue_free()


# ---------------------------------------------------------------- goodbyes
func bye(kind: String) -> void:
	m._skip_to(1 if int(g.level_info["n"]) != 1 else 4)
	m.set_physics_process(false)
	g.playing = false
	m.done = true
	nobody()
	theirs()
	var f: Node3D = (load("res://scripts/line/farewell.gd") as GDScript).new()
	g.add_child(f)
	m.farewell = f
	f.play(g, kind, kind)
	f.find_children("*", "CanvasLayer", true, false).map(func(c): c.visible = false)
	await roll("bye_" + kind, 10.6)


func s_camel() -> void:
	await bye("duchess")


func s_byedonkey() -> void:
	await bye("barnaby")


# ---------------------------------------------------------------- big things
func s_bridge() -> void:         # level 10: it falls
	m._skip_to(6)
	await wait(0.5)
	nobody()
	theirs()
	hide_us()
	m._phase = 2
	m._t = 20.0
	print("BRIDGE ", m._b_key())
	await roll("bridge", 5.2, func(_t: float, _k: float) -> void: nobody())


func s_train() -> void:          # level 11: the train on the bridge, and then neither
	m._skip_to(6)
	await wait(0.5)
	nobody()
	hide_us()
	var r: Node = m.level._ride
	var eye := Vector3(m.level._x, m.level._rail, 0)          # (as place_train.gd _for_pictures does)
	r.at_once(19.0)
	r.to_gorge()
	var gone := 0.0
	while gone < 330.0:
		r.step(0.1, eye)
		gone += 1.9
	r.roll(0.0)
	for i in 200:
		r.step(0.1, eye)
	await wait(0.5)
	print("TRAIN speed %.1f gorge %s" % [r.speed, r.gorge])
	m._phase = 2
	mine()
	m._b_key()
	await roll("train", 6.8, func(t: float, _k: float) -> void:
		m.level.last_shot(cam, t)
		nobody())


# ---------------------------------------------------------------- through your own eyes
## You fight: a hand on the mouse that turns like a person's, bursts, and the real game round you. `foes`: [kit, plan x, plan y].
func fight(nm: String, secs: float, me_: Array, to: Array, foes: Array, us: Array, o := {}) -> void:
	theirs()
	nobody()
	g.playing = true
	g.calm = false
	g.view.visible = true
	g.hud.visible = not tall and not o.has("bare")
	S.set("line_keys", false)
	S.set("line_help", false)
	S.set("fov", float(o.get("fov", 72.0)))
	g.safe_until[g.me.uid] = g.clock + 900.0
	stand(m.level.near(at(me_[0], me_[1])), at(to[0], to[1], 1.3))
	var i := 0
	for q in us:
		var u: Node = g.squad()[i]
		u.visible = true
		u.global_position = m.level.near(at(q[0], q[1])) + Vector3(0, 0.1, 0)
		u.brain.holding = u.global_position
		var d: Vector3 = at(to[0], to[1], 1.3) - u.eye()
		u.ctl["yaw"] = atan2(-d.x, -d.z)
		i += 1
	var they: Array = []
	for q in foes:
		var u: Node = m._put(q[0], "guard", at(q[1], q[2]), g.me.global_position - at(q[1], q[2]))
		they.append(u)
	for q in o.get("drums", []):
		g.shots.add_drum(m.level.near(at(q[0], q[1])))
	await wait(float(o.get("before", 0.7)))
	for u in they:
		if is_instance_valid(u) and u.brain:
			u.brain.awake = true
	var vel := Vector2.ZERO
	var goal: Node = null
	var firing := 0.0
	var pause := float(o.get("hold", 0.25))
	var gone := {}
	print("ROLL %s %d" % [nm, frame])
	var n := int(secs * FPS)
	if o.has("walk"):
		Input.action_press("forward", float(o["walk"]))
	if o.has("side"):
		Input.action_press("right" if float(o["side"]) > 0.0 else "left", absf(float(o["side"])))
	if o.has("sights"):
		g.sight_on = true
	for f in n:
		var t := f * DT
		if goal == null or not is_instance_valid(goal) or not goal.active():
			if goal != null:
				pause = 0.18
			goal = null
			var bk := 1e9
			for u in they:
				if is_instance_valid(u) and u.active() and g.clear_line(g.me.eye(), u.global_position + Vector3(0, 1.2, 0)):
					var w: Vector3 = u.global_position + Vector3(0, 1.2, 0) - g.me.eye()
					var k := absf(angle_difference(g._yaw, atan2(-w.x, -w.z))) * 20.0 + w.length() * 0.2
					if k < bk:
						bk = k
						goal = u
		var p: Vector3 = goal.global_position + Vector3(0, 1.18, 0) if goal else at(to[0], to[1], 1.3)
		if o.has("shoot") and t > float(o["shoot"][2]) and not gone.has("drum"):
			p = at(o["shoot"][0], o["shoot"][1], 0.5)
		var d: Vector3 = p - g.me.eye()
		var want := Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		var err := Vector2(angle_difference(g._yaw, want.x), want.y - g._pitch)
		vel += (err * 95.0 - vel * 17.0) * DT          # a hand, not a machine: it speeds up, swings a little too far, and settles
		g._yaw = wrapf(g._yaw + vel.x * DT, -PI, PI)
		g._pitch = clampf(g._pitch + vel.y * DT, -1.4, 1.4)
		pause -= DT
		if pause <= 0.0 and err.length() < 0.035 + 0.3 / maxf(d.length(), 1.0) * 0.3:
			firing = 0.26
		firing -= DT
		if firing > 0.0:
			Input.action_press("fire")
		else:
			Input.action_release("fire")
		if o.has("nade") and t >= float(o["nade"]) and not gone.has("nade"):
			gone["nade"] = true
			key("grenade")
		if o.has("bangs"):
			for q in o["bangs"]:
				if t >= float(q[2]) and not gone.has(q):
					gone[q] = true
					bang(at(q[0], q[1]), float(q[3]))
		g.me.hp = g.me.max_hp
		g.calls.lines.clear()          # (the radio's words would lie under the caption)
		g.calls._queue.clear()
		await process_frame
	for a in ["fire", "forward", "left", "right"]:
		Input.action_release(a)
	print("CUT %s %d" % [nm, frame])
	g.hud.visible = false


func s_fight1() -> void:          # the square, at dawn, close
	m._skip_to(4)
	await wait(0.3)
	m.set_physics_process(false)
	await fight("fight1", 5.0, [131, 117.5], [131, 130], [["e_rifle", 128.2, 126.5], ["e_storm", 134.2, 128], ["e_rifle", 125.5, 131], ["e_armor", 131.8, 133.5], ["e_rifle", 137.5, 132]], [[127.6, 119], [134.6, 119.6], [124, 117], [138, 117.6]],
		{"walk": 0.35, "bare": true, "bangs": [[140, 141, 1.3, 3.0], [122, 141, 2.9, 2.8]]})


func s_fight2() -> void:          # Main Street, uphill, with everything on the screen
	m._skip_to(4)
	await wait(8.0)
	m.set_physics_process(false)
	await fight("fight2", 5.0, [131, 84], [131, 96], [["e_rifle", 129.2, 94], ["e_storm", 133, 97], ["e_rifle", 128.6, 101], ["e_armor", 131.4, 103], ["e_rifle", 133.4, 107]], [[128.4, 86], [133.8, 87], [128.4, 82], [134, 81]],
		{"walk": 0.5, "bangs": [[135, 112, 1.2, 3.0], [128, 111, 3.0, 2.6]]})


func s_fight3() -> void:          # through the sight
	m._skip_to(4)
	await wait(0.3)
	m.set_physics_process(false)
	await fight("fight3", 4.0, [131, 100], [131, 118], [["e_rifle", 129.4, 113], ["e_storm", 132.4, 116], ["e_armor", 131, 121], ["e_rifle", 134, 124]], [[128.2, 103], [134.2, 104], [128, 98], [134, 97]],
		{"sights": true, "bare": true, "bangs": [[136, 128, 0.9, 3.0]]})


# ---------------------------------------------------------------- places
## One look at a place: --view=<name in the plan's "views">, or x:y:h:x:y:h:fov (h above the sea). The camera glides a little.
func s_views() -> void:           # many of them, two pictures each: to choose from
	stage()
	await wait(1.0)
	for nm: String in S.arg("views").split(","):
		await _view(nm, 0.12, nm.replace(":", "_"))


func s_view() -> void:
	stage()
	await wait(1.0)
	await _view(S.arg("view"), float(S.arg("secs", "1.6")), "view")


func _view(nm: String, secs: float, called: String) -> void:
	var v: Array = Array(nm.split(":")).map(func(q: String) -> float: return float(q)) + ["abs"] if nm.contains(":") else m.plan["views"][nm]
	var a: Vector3 = m._pt([v[0], v[1]]) * Vector3(1, 0, 1)
	a.y = float(v[2]) if v.size() > 7 else m.level.ground_at(a.x, a.z) + float(v[2]) if m.level.has_method("ground_at") else float(v[2])
	var b_: Vector3 = m._pt([v[3], v[4]]) * Vector3(1, 0, 1) + Vector3(0, float(v[5]), 0)
	var side := (b_ - a).normalized().cross(Vector3.UP)
	await roll(called, secs, func(t: float, k: float) -> void:
		look(a + (b_ - a).normalized() * (k * 1.6 * secs) + side * (k - 0.5) * 1.2 * secs, b_, float(v[6]) - 2.0 * k))


## Level 5: a fortress wall from the inside. And then the gorillas come in.
func s_wild() -> void:
	safe()
	nobody()
	await wait(0.3)
	var w: Dictionary = {}
	for q in m.level.weak:
		if str(q["id"]).contains(S.arg("wall", "stone")) or str(q["name"]).to_lower().contains(S.arg("wall", "stone")):
			w = q
	if w.is_empty():
		w = m.level.weak[2]
	w["later"] = false
	print("WALLS ", m.level.weak.map(func(q): return [q["id"], q["name"], q["stage"]]), " this one ", w["id"], " pos ", w["pos"], " from ", w["from"], " look ", w["look"])
	hide_us()
	var in_: Vector3 = (w["look"] as Vector3).normalized()          # (its "pos" and "from" are both outside: where they push and where they start to run)
	var out_ := -in_
	var side := in_.cross(Vector3.UP)
	g.me.global_position = m._by((w["pos"] as Vector3) + out_ * 14.0) + Vector3(0, 0.2, 0)
	var k := 0
	for a in m.troop.apes:
		if a["job"] == "ride":
			continue
		var p: Vector3 = m._by((w["pos"] as Vector3) + out_ * (6.0 + 1.6 * k) + side * (1.6 if k % 2 else -1.6))
		a["pos"] = p
		a["node"].global_position = p
		a["job"] = "follow"
		k += 1
	await wait(0.3)
	print("WILD ", m.troop.order({"kind": "wall", "ref": w, "pos": w["pos"], "name": "the wall", "wide": w["wide"]}))
	mine()
	var mid: Vector3 = w["pos"]
	var eye := mid + in_ * 9.0 + side * 2.0
	var to := mid
	if S.has_arg("outside"):
		eye = mid + out_ * 6.0 - side * 5.5          # (from the other side: a palm stands on this one)
		to = mid + out_ * 1.4
	eye.y = m.level.ground_at(eye.x, eye.z) + 1.25
	var there := [false]
	await roll("wild2" if S.has_arg("outside") else "wild", 5.6, func(t: float, _k2: float) -> void:
		if w["broken"] and not there[0]:
			there[0] = true
			print("BROKEN at %.2f" % t)
		look(eye, Vector3(to.x, m.level.ground_at(eye.x, eye.z) + 1.7, to.z), 56.0))


## Side by side: the five of you on the quay, firing. The soldiers are placed; the guns, flashes, tracers and bangs are the game's.
func s_squad() -> void:
	stage()
	await wait(0.2)
	var x := 120.0
	var y := 56.0
	var G: GDScript = load("res://scripts/line/guns.gd")
	var men: Array = []
	for q in [["rifleman", -3.0, 0.0, true], ["heavy", -1.4, 0.5, false], ["medic", 0.1, -0.2, true], ["sniper", 1.6, 0.6, false], ["engineer", 3.1, 0.1, true]]:
		var c := soldier(str(G.KIT[q[0]]["body"]), at(x + q[2], y + q[1]), 270.0, {"aim": 1.0, "kneel": q[3], "crouch": 0.0}, 0.0, q[0] == "medic")
		men.append({"c": c, "next": 0.05 + 0.13 * men.size(), "left": 6 + men.size() % 3})
	await wait(1.0)
	var did := {}
	await roll("squad", 3.4, func(t: float, k: float) -> void:
		look(at(x + 5.4 - 0.5 * k, y - 5.2, 1.15), at(x - 0.9, y + 0.4, 1.0), 31.0)
		for w in men:
			var st: Dictionary = w["c"][1]
			st["firing"] = t >= float(w["next"]) and int(w["left"]) > 0
			if t >= float(w["next"]) and int(w["left"]) > 0:
				w["left"] -= 1
				w["next"] = t + 0.11
				if int(w["left"]) == 0:
					w["left"] = 5 + randi() % 4
					w["next"] = t + 0.35 + randf() * 0.3
				var mz: Node3D = w["c"][0].get_node("Muzzle1")
				g.fx.muzzle_flash(mz, 0.8)
				var far: Vector3 = at(x - 42.0, y + randf_range(-6, 6), randf_range(0.5, 3.0))
				g.shots._tracer(mz.global_position, far, 1)
				g.sound("guns/rifle_near", mz.global_position, -4.0, randf_range(0.95, 1.05))
		for b_ in [[0.7, -34, 5, 3.0], [1.7, -30, -4, 2.8], [2.5, -38, 1, 3.2]]:
			if t > b_[0] and not did.has(b_[0]):
				did[b_[0]] = true
				bang(at(x + b_[1], y + b_[2]), b_[3]))


## The cover: all of them, and what's behind them.
func s_cover() -> void:
	stage()
	await wait(0.2)
	var x := 120.0
	var y := 56.0
	var G: GDScript = load("res://scripts/line/guns.gd")
	var spots: Array = [["heavy", 1.35, 2.3], ["medic", -1.35, 2.1], ["sniper", 2.5, 3.6], ["engineer", -2.6, 3.4]] if not tall else [["heavy", 0.95, 2.1], ["medic", -0.95, 2.0], ["sniper", 1.75, 3.7], ["engineer", -1.8, 3.5]]
	for q in spots:
		var c := soldier(str(G.KIT[q[0]]["body"]), at(x - q[2], y + q[1]), 90.0, {"aim": 0.0}, 0.0, q[0] == "medic")
		c[1]["look_at"] = Vector3(0, 1.5, -8)
	var d := pet("barnaby", 1, at(x, y), 90.0, {"carry": true, "bags": true, "chew": true}, 0.0)
	d[1]["alert"] = false
	await wait(0.9)
	bang(at(x - 15, y + 3.0), 3.4)
	bang(at(x - 17, y - 5.0), 3.0)
	await roll("cover", 1.6, func(_t: float, _k: float) -> void:
		look(at(x + 3.5, y - 0.25, 0.92), at(x - 1.0, y, 1.12), 44.0))
