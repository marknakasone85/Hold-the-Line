extends Node3D
## The boxes that say TOYS (level 9; the owner's idea, 2026-12-29: "they break open containers that are being used to illegally export their
## marsupial friends for evil means and save them at the port"). Somebody knocks from inside. You break the lock, the doors swing open, and out
## they hop: the quokkas, then Matilda's little sister and her friends, then a wombat with a koala asleep on his back.
## That's why the quokkas bring you grenades afterwards (quokkas.gd): you let their friends out.
##   setup(game)             the doors, the straw and the eyes behind the bars belong to the place: place_port.gd "toys", open_toys()
##   out(i, k, show)         box i is open, it's the k-th one: whoever is in the k-th one comes out (show = false: it was opened long ago)
##   star(i)                 the first one out of box i, for a camera
## Every computer plays this by itself: nobody can hurt them, nobody aims at them, and nothing depends on where they are.

const Animals := preload("res://scripts/battle/models_animal.gd")
const Quokka := preload("res://scripts/battle/models_animal_quokka.gd")
## Who is in the first, the second, the third box that's opened: [kind, which, size]
const CAST := [[["quokka", 0, 1.0], ["quokka", 1, 1.0], ["quokka", 2, 1.0], ["quokka", 1, 0.86]],
	[["kangaroo", 0, 0.62], ["kangaroo", 0, 0.46], ["kangaroo", 0, 0.52]],
	[["quokka", Quokka.WOMBAT, 1.12], ["quokka", Quokka.KOALA, 1.0], ["quokka", Quokka.WOMBAT, 0.84]]]
const GLAD := 5.5                    # seconds they jump about in front of the box
const NAMES := {"0:0": "Quokka", "1:0": "Tilly, Matilda's little sister", "2:0": "Wombat"}

var game: Node
var list: Array = []                 # {node, st, kind, box, state, t, wait, spot, home, path, pi, v}
var gone := [false, false, false]    # that box is open
var _knock := [2.0, 3.4, 5.1]        # seconds until somebody knocks in there again
var _knocked := [-9.0, -9.0, -9.0]


func setup(g: Node) -> void:
	game = g


func star(i: int) -> Node3D:
	for a in list:
		if a["box"] == i:
			return a["node"]
	return null


## Somebody is knocking in there right now.
func knocking(i: int) -> bool:
	return not gone[i] and game.clock - float(_knocked[i]) < 1.3


func out(i: int, k: int, show: bool) -> void:
	if gone[i]:
		return
	gone[i] = true
	print("LINE box %d is open, the %d. one%s" % [i, k + 1, "" if show else " (long ago)"])
	var s: Array = game.level.spots["toys"][i]          # [in front of the doors, which way they open, inside]
	var way: Vector3 = s[1]
	var side := way.cross(Vector3.UP)
	var homes: Array = (game.level.spots.get("quokkas", []) as Array).duplicate()
	homes.sort_custom(func(a, b): return (a as Vector3).distance_squared_to(s[0]) < (b as Vector3).distance_squared_to(s[0]))
	var on: Node3D = null
	for j in (CAST[k] as Array).size():
		var c: Array = CAST[k][j]
		var n: Node3D = Quokka.build(int(c[1])) if c[0] == "quokka" else Animals.build(c[0], 0)
		var rides: bool = c[0] == "quokka" and int(c[1]) == Quokka.KOALA
		(on if rides else self).add_child(n)
		n.scale = Vector3.ONE * float(c[2])
		var a := {"node": n, "st": {"speed": 0.0}, "kind": c[0], "box": i, "state": "in", "t": 0.0, "wait": 0.75 + 0.55 * j, "v": 0.0, "path": PackedVector3Array(), "pi": 0, "name": NAMES.get("%d:%d" % [k, j], ""),
			"spot": (s[0] as Vector3) + way * (1.5 + 0.5 * (j % 2)) + side * (float(j) - 1.2) * 0.95, "home": homes[(j + k) % homes.size()] if not homes.is_empty() else s[0], "rides": rides}
		if rides:                                      # asleep on somebody's back, and stays asleep
			n.scale = Vector3.ONE * float(c[2]) / float(CAST[k][0][2])
			n.position = Vector3(0, 0.36, 0.13)
			a["state"] = "rides"
		else:
			n.global_position = (s[2] as Vector3) + side * (float(j) - 1.0) * 0.42 - way * 0.35 * (j % 2)
			_face(n, way, 1.0)
			if on == null:
				on = n
			if not show:
				a["state"] = "home"
				n.global_position = _down(a["home"])
		_no_bag(a)
		list.append(a)


## Only Matilda has a bag.
func _no_bag(a: Dictionary) -> void:
	if a["kind"] != "kangaroo":
		return
	var sk := (a["node"] as Node3D).get_node_or_null("Skeleton") as Skeleton3D
	if sk and sk.find_bone("Pack") >= 0:
		sk.set_bone_pose_scale(sk.find_bone("Pack"), Vector3.ONE * 0.001)


func _process(dt: float) -> void:
	if game == null or game.me == null or not is_instance_valid(game.mission):
		return
	var me: Vector3 = game.me.global_position
	for i in 3:
		if gone[i]:
			continue
		var s: Array = game.level.spots["toys"][i]
		var far: float = me.distance_to(s[0])
		_knock[i] = float(_knock[i]) - dt
		if float(_knock[i]) <= 0.0 and game.playing:
			_knock[i] = randf_range(3.2, 5.5) if far > 9.0 else randf_range(1.8, 2.8)
			if far < 45.0:
				_knocked[i] = game.clock
				game.level.shake_toys(i)
				for k in 3:
					get_tree().create_timer(0.17 * k).timeout.connect(func() -> void:
						if is_instance_valid(game) and not gone[i]:
							game.bank.play("hit/wood", s[2] + Vector3(0, 0.6, 0), 4.0 - k, 0.72 + 0.05 * k))
	for a in list:
		_one(a, dt, me)


func _one(a: Dictionary, dt: float, me: Vector3) -> void:
	var n: Node3D = a["node"]
	var st: Dictionary = a["st"]
	var far: float = n.global_position.distance_to(me)
	a["t"] = float(a["t"]) + dt
	var t: float = a["t"]
	var want := 0.0
	var to: Vector3 = a["spot"]
	var fight: bool = game.mission.step == 3 and game.mission._phase == 2
	match a["state"]:
		"rides":
			st["sit"] = true
			st["look_at"] = Vector3(0.1, 0.1, -0.5)          # nodding off
			n.position.y = 0.36 + 0.03 * absf(sin(game.clock * 9.0)) * clampf(float((list.filter(func(o): return o["box"] == a["box"])[0] as Dictionary)["v"]), 0.0, 1.0)
		"in":
			st["sit"] = false
			if t > float(a["wait"]):
				a["state"] = "out"
				a["t"] = 0.0
		"out":
			want = 2.8
			if _flat(n.global_position, to) < 0.3 or t > 4.0:
				a["state"] = "glad"
				a["t"] = 0.0
		"glad":
			_face(n, game.cam.global_position - n.global_position, dt * 5.0)
			st["look_at"] = n.to_local(game.cam.global_position)
			if a["kind"] == "kangaroo":
				st["hop"] = fmod(t + float(a["wait"]), 0.95) < 0.4
				st["alert"] = true
			else:
				st["sit"] = true
				st["happy"] = 1.0 if t < GLAD - 1.0 else 0.0
			if t > GLAD + float(a["wait"]) * 0.6:
				a["state"] = "goes"
				a["t"] = 0.0
				a["path"] = game.level.path(n.global_position, a["home"])
				a["pi"] = 1
				for q in ["look_at", "happy", "hop", "alert"]:
					st.erase(q)
		"goes":
			var way: PackedVector3Array = a["path"]
			while int(a["pi"]) < way.size() and _flat(way[int(a["pi"])], n.global_position) < 0.4:
				a["pi"] = int(a["pi"]) + 1
			if int(a["pi"]) >= way.size() or t > 25.0:
				a["state"] = "home"
				a["t"] = randf() * 3.0
			else:
				want = 3.6
				to = way[int(a["pi"])]
		"home":
			n.visible = n.visible and not (fight and far > 9.0 and not game.cam.is_position_in_frustum(n.global_position + Vector3(0, 0.4, 0))) or not fight and game.mission.step >= 3
			st["sit"] = not fight
			st["scared"] = fight and a["kind"] != "kangaroo"          # flat behind the boxes until it's quiet
			st["hop"] = not fight and fmod(t, 5.3) < 0.4
			if not fight and far < 9.0:
				_face(n, me - n.global_position, dt * 3.0)
				st["look_at"] = n.to_local(me + Vector3(0, 1.5, 0))
			else:
				st.erase("look_at")
	a["v"] = move_toward(float(a["v"]), want, dt * 10.0)
	var v: float = a["v"]
	st["speed"] = v
	if v > 0.05 and a["state"] in ["out", "goes"]:
		var d := to - n.global_position
		_face(n, d, dt * 9.0)
		n.global_position = _down(n.global_position - n.global_basis.z.normalized() * minf(v * dt, 0.3))
	if n.visible and (far < 70.0 or a["state"] != "home"):
		Animals.animate(n, st, dt)
		_no_bag(a)


func _down(p: Vector3) -> Vector3:
	var g: Dictionary = game.ground_under(p + Vector3(0, 0.35, 0))
	return Vector3(p.x, (g["position"] as Vector3).y, p.z) if not g.is_empty() and absf((g["position"] as Vector3).y - p.y) < 0.9 else p


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _face(n: Node3D, to: Vector3, k: float) -> void:
	to.y = 0.0
	if to.length() > 0.05:
		var s := n.scale
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, k))
		n.scale = s
