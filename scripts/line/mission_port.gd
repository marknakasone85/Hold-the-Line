extends "res://scripts/line/mission_base.gd"
## Mission 9, Container Port: in by patrol boat under the great bridge, through a maze of steel boxes, up the cranes (each can let
## a container fall on whatever is under it), hold the quay, send Matilda the kangaroo to the fuel tanks, and get aboard the
## Admiral's ship before it leaves. New here: cranes, containers that fall, the fastest delivery in Australia (F).

const POUCH_REST := 14.0

var quokkas: Node3D                 # they bring you grenades while you hold the quay (quokkas.gd)
var _boat: Node3D
var _hop_t := 0.0
var _parcel := Vector3.INF         # where Matilda is taking a bomb pack
var _papers := false
var _sent_by: Node = null           # whose bomb pack it is
var _idle := Vector3.INF           # where she is hopping to while she waits
var _idle_way := PackedVector3Array()
var _idle_i := 0
var _idle_t := 3.0


const KICK_REST := 9.0
const KICK_HITS := 0.30           # seconds from "now!" until her feet are there (models_animal_kangaroo.gd)

var _kick_at: Node = null         # whom she's on her way to
var _kick_t := -1.0               # since she began
var _kick_path_t := 0.0
var _rest_of := POUCH_REST
var _auto_kick := 0.0                # (the test player)


func shared() -> Array:
	return ["_hop_t", "_rest_of"]


func shows() -> Array:
	return ["_quokkas_come"]


## They live on the host's computer, and the others see them (quokkas.gd cast()).
func _quokkas_come() -> void:
	quokkas = (load("res://scripts/line/quokkas.gd") as GDScript).new()
	quokkas.name = "Quokkas"
	game.add_child(quokkas)
	quokkas.setup(game)
	if game.wire:
		game.wire.cast("quokkas", quokkas)


func _set_up() -> void:
	_check = _spot("pier")
	for d in level.spots.get("drums", []):
		game.shots.add_drum(d)
	for c in level.spots.get("crates", []):
		_ammo_box(c)
	for p in plan.get("mounts", []):
		add_mount("hmg", _pt(p.slice(0, 2)), float(p[2]), 1.3)
	add_targets("tank", level.spots.get("tanks", []), {"mark": "Fuel tank", "text": "put a bomb pack on the fuel tank", "lift": 0.4, "bangs": 6, "r": 3.8,
		"also": (level.props["tanks"] as Array).map(func(n: Node3D) -> Array: return ring_of(n.global_position, level.TANK_R + 1.0, 14, 0.4))})


func _ride() -> void:
	var way: Array = level.spots.get("water", [])
	_boat = carrier("boat", way[0] if not way.is_empty() else _spot("pier"))
	board_all(_boat)
	say("hq", "All call signs, Home Plate. The Admiral's ship is loading for an island that isn't on any map.", "r1")
	say("hq", "It leaves within the hour. I'd like it not to.", "r2")
	_begin.call_deferred(1)


func _step(n: int) -> void:
	match n:
		1:
			title = "Into the harbour"
			hint = "Shoot from the boat: the pier and the tugs are full of them."
			_guards("water", ["e_rifle", "e_storm", "e_rocket", "e_rifle"])
			_houses("water", 1, _spot("pier"), ["e_rifle", "e_sniper"])
			var way: Array = level.spots.get("water", [])
			if way.size() > 1:
				_boat.go(way, 8.0)
				_boat.arrived.connect(func() -> void: _ashore(), CONNECT_ONE_SHOT)
			else:
				_ashore.call_deferred()
			say("heavy", "Ten thousand boxes. If I were an Admiral, I'd hide in a green one.", "a1")
		2:
			_check = _by(_spot("pier"))
			title = "Take the two cranes"
			hint = "Up the stairs to the cabin of each crane. Pull the lever and see what falls."
			_guards("maze", ["e_rifle", "e_storm", "e_rifle", "e_armor", "e_storm"])
			_houses("maze", 2, _spot("pier"), ["e_rifle", "e_sniper", "e_storm"])
			for i in 2:
				var c := _spot("crane%d" % i)
				game.uses.append({"id": "crane%d" % i, "pos": c, "r": 2.4, "text": "Hold E: pull the lever", "secs": 1.6, "mark": "Crane", "job": "climb up, hold E"})
			put_animal("kangaroo", "Matilda", _by(_spot("pouch")), PI)
			say("sniper", "From up there you see the whole maze. And you can drop things.", "b1", _spot("crane0"))
			say("engineer", "This is Matilda. She has a pouch, and I have bomb packs. We've talked.", "b2", _spot("pouch"))
			say("engineer", "That quay used to be her meadow. She wants it back.", "b2b", _spot("pouch"))
		3:
			_check = _by(_spot("quay"))
			title = "Take the quay"
			hint = "The open place between the ship and the boxes."
			aim = _spot("quay")
			aim_name = "Quay"
			_hold = 0.0
			_wave = 0
			_guards("quay", ["e_rifle", "e_storm", "e_rifle"])
		4:
			_check = _by(_spot("quay"))
			title = "Blow up the fuel"
			hint = "Three tanks. A ship without fuel stays where it is. Matilda is quicker than you."
			ask_targets("tank")
			_guards("tanks", ["e_rifle", "e_storm", "e_armor", "e_mg"])
			_houses("tanks", 2, _spot("quay"), ["e_rifle", "e_sniper"])
			say("hq", "No fuel, no journey. Three tanks behind the sheds.", "d1", next_target("tank", _check))
		5:
			_check = _by(_spot("gangway"))
			title = "Get aboard the ship"
			hint = "Up the gangway and to the top. The Admiral's cabin is behind the bridge."
			tasks = [["Get to the ship's bridge", false, "up, always up"], ["Crack the Admiral's safe", false, "hold E there for ten seconds"], ["Get off before it burns", false, ""]]
			aim = _spot("safe")
			aim_name = "Admiral's cabin"
			_guards("ship", ["e_rifle", "e_storm", "e_armor", "e_rifle"])
			_houses("ship", 6, _spot("gangway"), ["e_rifle", "e_storm", "e_mg", "e_armor"])
			game.uses.append({"id": "safe", "pos": _spot("safe"), "r": 2.4, "text": "Hold E: crack the safe", "secs": 10.0, "mark": "Safe", "job": "hold E there"})
			say("medic", "I get seasick. Even when it's tied up.", "e1", _spot("gangway"))


func _ashore() -> void:
	get_off(_boat, _by(_spot("pier")))
	_boat.hover()
	_begin(2)


func _skipped(n: int) -> void:
	if _boat == null:
		_boat = carrier("boat", (level.spots.get("water", [_spot("pier")]) as Array)[-1])
		_boat.hover()
	if n >= 3:
		put_animal("kangaroo", "Matilda", _by(_spot("pouch")), PI)
	if n >= 5:
		for t in _targets["tank"]:
			drop_target(t, false)


func _run(dt: float, me: Vector3) -> void:
	var n := _left()
	_matilda(dt, me)
	if quokkas == null and step >= 3:
		all_do("_quokkas_come")
	if quokkas:
		quokkas.on = step == 3 and _phase == 2          # while the waves come
		quokkas.play = step == 3 and _phase in [1, 3] or step == 4
	if step in [2, 4, 5]:
		_flush(dt, n)
	match step:
		1:
			_count_left()
			aim = _spot("pier")
			aim_name = "Pier"
		2:
			var left: Array = [0, 1].filter(func(i): return game.uses.any(func(u): return str(u["id"]) == "crane%d" % i))
			tasks = [["Pull the lever in the first crane", not 0 in left, "stairs go up inside its leg"], ["Pull the lever in the second crane", not 1 in left, ""]]
			if left.is_empty():
				_begin(3)
				return
			aim = _spot("crane%d" % (left[0] if left.size() == 1 or me.distance_to(_spot("crane0")) < me.distance_to(_spot("crane1")) else left[1]))
			aim_name = "Crane"
		3:
			hold_place(dt, me, {"at": _spot("quay"), "name": "quay", "won": "The quay is yours!", "check": _by(_spot("quay")), "fall": "the boxes",
				"then": "They come out of the maze, along the quay, and down from the ship.",
				"lines": ["Is there anybody in those boxes who ISN'T a soldier?", "One more. The ship's horn just went."],
				"ready": func() -> void: say("hq", "He wants to load his last boxes. He needs your quay for it.", "h1", Vector3.INF, 0.7)},
				_send_wave, func() -> void: _begin(4))
		4:
			tasks = [["Blow up the fuel tanks: %d of %d" % [_targets["tank"].size() - targets_left("tank"), _targets["tank"].size()], targets_left("tank") == 0, "F sends Matilda, B sets it off"]]
			aim = next_target("tank", me)
			aim_name = "Fuel tank"
			if targets_left("tank") == 0:
				say("heavy", "I can feel that on my eyebrows. I had eyebrows.", "d3")
				_begin(5)
		5:
			_ship(me)


func _used(u: Dictionary) -> void:
	var id := str(u["id"])
	if id.begins_with("crane"):
		game.uses.erase(u)
		var i := int(id.right(1))
		game.bank.play("door/metal_open", u["pos"], 6.0, 0.7)
		act("fell", [id])
		var p := _spot("drop%d" % i)
		_later.append([1.3, p + Vector3(0, 0.8, 0)])
		_later.append([1.5, p + Vector3(2.5, 0.8, 1.0)])
		game.hud.banner("Look out below!", "One crane to go." if game.uses.any(func(o): return str(o["id"]).begins_with("crane")) else "Now the quay.")
		say("heavy", ["Oops.", "It said fragile on it. Not any more."][i], "", p)
	elif id == "safe":
		game.uses.erase(u)
		_papers = true
		_phase = 2
		_t = 0.0
		tasks = [["Get to the ship's bridge", true, ""], ["Crack the Admiral's safe", true, ""], ["Get off before it burns", false, "follow the dots on the map"]]
		game.bank.play("door/metal_open", _spot("safe"), 4.0)
		say("engineer", "The ship's papers. The owner has a name. Magnus Scorn.", "e3")
		say("hq", "Say that again? ...Magnus Scorn. At last. The Admiral slipped away by train. Never mind him. Get off that ship!", "e4", _spot("exit"), 0.7)
		title = "Get off the ship"
		hint = "Down the gangway. It's going to blow."
		game.hud.banner("You have a name: Magnus Scorn", "Now get off the ship!")
		aim = _spot("exit")
		aim_name = "Off the ship"
		_check = _by(_spot("safe"))
		for i in 9:
			_later.append([5.0 + i * 4.0, _spot("hold%d" % (i % 3)) + Vector3(randf_range(-3, 3), 1.0, randf_range(-3, 3))])


func _ship(me: Vector3) -> void:
	if _phase == 0 and me.distance_to(_spot("safe")) < 8.0:
		_phase = 1
		tasks[0][1] = true
	if _phase == 1 and game.held("safe") > 1.0 and not _said.has("e2"):
		_come(8, _from("quay"), _spot("safe"), ["e_storm", "e_rifle", "e_armor"])
		say("heavy", "They're coming up the gangway!", "e2", _spot("gangway"), 1.0)
	if _phase == 2:
		counter = "%d m to go" % int(me.distance_to(aim))
		if me.distance_to(_spot("exit")) < 5.0:
			_finish()


func _blast(p: Vector3, r: float, who: Node) -> void:
	for t in hit_targets(p, r, who):
		game.hud.banner("A tank is gone!", "%d to go." % targets_left("tank") if targets_left("tank") > 0 else "That ship isn't going anywhere.")


func _send_wave(n: int) -> void:
	var c := _spot("quay")
	match n:
		1:
			_come(9, _from("maze"), c, ["e_rifle", "e_storm", "e_rifle"])
			_truck("gate", 8, c)
			say("sniper", "Out of the maze! And a truck at the gate!", "w1", _from("maze"), 0.9)
		2:
			_come(9, _from("ship"), c, ["e_storm", "e_rifle", "e_mg"])
			_truck("gate", 8, c, ["e_rifle", "e_mg", "e_storm"])
			say("medic", "They're coming down from the ship!", "w2", _from("ship"), 0.9)
		3:
			_come(9, _from("maze"), c, ["e_armor", "e_rifle", "e_storm"])
			_come(8, _from("ship"), c, ["e_rifle", "e_rocket", "e_storm"])
			if plan.has("car"):
				_car(plan["car"])
			say("sniper", "Both sides, and an armoured car between the boxes!", "w3", _from("maze"), 1.0)


## Who's got something for you, so that nobody has to guess what a quokka wants.
func paint_over(hud: Node, sz: Vector2) -> void:
	if not is_instance_valid(quokkas) or game.me.ads > 0.5:
		return
	for q in quokkas.list:
		if q["node"].visible and q["grenade"].visible and q["node"].global_position.distance_to(game.me.global_position) < 18.0:
			hud.helper.name_over(sz, q["node"], 0.75, "Quokka", "a grenade for you: walk up to it", false)


# ---- Matilda: look, F, and she's there before you've finished the sentence
func _aimed() -> Vector3:
	var eye: Vector3 = game.eyes_of(by())[0]
	var ahead: Vector3 = game.eyes_of(by())[1]
	var best := Vector3.INF
	var bk := 0.0
	for g in _targets:
		for t in _targets[g]:
			if not t["up"] or not game.uses.any(func(o): return str(o["id"]) == str(t["id"])):
				continue
			var to: Vector3 = (t["pos"] as Vector3) + Vector3(0, 1, 0) - eye
			var k := 1.0 - ahead.angle_to(to) / (0.10 + 3.0 / maxf(to.length(), 1.0))
			if k > bk:
				bk = k
				best = t["pos"]
	return best


func f_hint() -> String:
	if animal == null or step < 2 or animal_state != "waiting" or game.me.riding:
		return ""
	var what := "hops there with a bomb pack" if _aimed() != Vector3.INF else "kicks him over" if looked_at_man(45.0, 0.3) else ""
	if what == "":
		return ""
	return "F: Matilda " + what if _hop_t <= 0.0 else "Matilda is having a snack: %d s" % ceili(_hop_t)


func _helper(d: Dictionary) -> Dictionary:
	if step < 2:
		return _only_name(d, "")
	var kicks := animal_state == "clear"
	d["ready"] = animal_state == "waiting" and _hop_t <= 0.0
	d["busy"] = d["busy"] or kicks
	d["now"] = "KICKS!" if kicks else "hops back" if animal_state == "back" else "is on her way" if d["busy"] else "is ready to hop" if d["ready"] else "has a snack: %d s" % ceili(_hop_t)
	d["wait"] = _hop_t
	d["of"] = _rest_of
	return d


func _animal_arrives(p: Vector3) -> void:
	if _kick_t < 0.0 and not is_instance_valid(_kick_at):
		see_job(_sent, p, 3.6, "Matilda puts a bomb pack there", "bomb")


## The one she's after is hers: your squad leaves him alone.
func hands_off(u: Node) -> bool:
	return is_instance_valid(_kick_at) and u == _kick_at


## F on a soldier: she's over there in three hops, back on her tail, and both feet in his chest. (Until 2026-12-27 she had nothing to do before
## the fuel tanks, and F only complained.)
func _go_and_kick(him: Node) -> void:
	_sent_by = by()
	if animal.global_position.distance_to(_sent_by.global_position) > 12.0:
		animal.global_position = _by(_sent_by.global_position, Vector3(1.6, 0, 1.4))
	var way: PackedVector3Array = level.path(animal.global_position, him.global_position)
	if way.size() < 2 or way[-1].distance_to(him.global_position) > 2.6:
		game.hud.note("Matilda can't get to him from here")
		return
	_kick_at = him
	_kick_t = -1.0
	_kick_path_t = 0.4
	send_animal(way, 9.5, 0.0)
	say("engineer", ["Boxing match, Matilda! Go on!", "Matilda! That one took your lunch!", "Three hops and a kick. Watch."][randi() % 3], "", animal.global_position)


func _kicking(dt: float) -> void:
	if _kick_t >= 0.0:                      # she's there
		var before := _kick_t
		_kick_t += dt
		if is_instance_valid(_kick_at) and _kick_at.alive:
			var d: Vector3 = _kick_at.global_position - animal.global_position
			animal.rotation.y = lerp_angle(animal.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 16.0))
			if _kick_at.brain:
				_kick_at.brain.puzzled(0.3)
			if before < KICK_HITS and _kick_t >= KICK_HITS:
				d.y = 0.0
				game.sound("hit/wood", animal.global_position, 12.0, 0.55)
				game.shake(animal.global_position, 4.0)
				_kick_at.fling(d.normalized() * 9.0 + Vector3(0, 5.5, 0), _sent_by.uid if is_instance_valid(_sent_by) else 0, "roo")
				helped_by("Matilda kicked one over")
				for u in game.foes():          # whoever saw that needs a moment
					if u.brain and u.global_position.distance_to(animal.global_position) < 10.0:
						u.brain.scare(animal.global_position, 2.0)
		if _kick_t > 1.3:
			_kick_t = -1.0
			_kick_at = null
			animal_does = {}
			animal_state = "waiting"
			charges = false
			_rest_of = KICK_REST
			_hop_t = KICK_REST
		return
	if _kick_at == null or animal_state != "going":
		return
	if not is_instance_valid(_kick_at) or not _kick_at.alive:          # somebody was quicker: the next one, or home
		_kick_at = null
		for u in game.foes():
			if is_man(u) and u.global_position.distance_to(animal.global_position) < 14.0 and absf(u.global_position.y - animal.global_position.y) < 1.5:
				_kick_at = u
				_kick_path_t = 0.0
				return
		animal_state = "waiting"
		_hop_t = 2.0
		return
	var far: float = _kick_at.global_position.distance_to(animal.global_position)
	if far < 11.0:
		see_job(_sent_by, _kick_at.global_position, 3.0, "Matilda: KICK!", "kick")
	if far < 1.7:
		_strike_now()
		return
	_kick_path_t -= dt
	if _kick_path_t <= 0.0:                 # he doesn't stand still
		_kick_path_t = 0.35
		var way: PackedVector3Array = level.path(animal.global_position, _kick_at.global_position)
		if way.size() > 1:
			_animal_path = way
			_animal_i = 1


func _strike_now() -> void:
	animal_state = "clear"
	_kick_t = 0.0
	animal_does = {"kick": true, "alert": true}


func _animal_key() -> void:
	if animal == null or step < 2 or animal_state != "waiting":
		return
	if _hop_t > 0.0:
		game.hud.note("Matilda is having a snack: %d s" % ceili(_hop_t))
		return
	var to := _aimed()
	if to == Vector3.INF:
		var him := looked_at_man(45.0, 0.3)
		if him:
			_go_and_kick(him)
		else:
			game.hud.note("Look at a soldier or at a gold mark, then press F")
		return
	_kick_at = null
	_sent_by = by()
	if animal.global_position.distance_to(_sent_by.global_position) > 12.0:
		animal.global_position = _by(_sent_by.global_position, Vector3(1.6, 0, 1.4))
	var way: PackedVector3Array = level.path(animal.global_position, to)
	if way.size() < 2:
		return
	_parcel = to
	send_animal(way, 9.5, 0.0)
	say("engineer", ["Special delivery!", "Don't stop for lunch, Matilda!", "Next-day delivery? Next-second."][randi() % 3], "", animal.global_position)


func _animal_there() -> void:
	if _kick_at != null:
		if is_instance_valid(_kick_at) and _kick_at.alive and _kick_at.global_position.distance_to(animal.global_position) < 2.4:
			_strike_now()
		else:                               # not here any more: after him (_kicking)
			animal_state = "going"
			_animal_i = _animal_path.size() - 1
			_kick_path_t = 0.0
		return
	game.shots.plant(_sent_by if is_instance_valid(_sent_by) and _sent_by.is_player else game.me, animal.global_position + Vector3(0, 0.05, 0), Vector3.UP)
	game.hud.banner("Delivered!", "Matilda is on her way back. Then press B.")
	_rest_of = POUCH_REST
	_hop_t = POUCH_REST
	helped_by("")


func _animal_clear() -> void:
	charges = false
	animal_state = "waiting"


func _matilda(dt: float, me: Vector3) -> void:
	_hop_t = maxf(0.0, _hop_t - dt)
	if animal:
		_kicking(dt)
	if animal and animal_state == "waiting" and animal.global_position.distance_to(me) > 18.0 and not game.cam.is_position_in_frustum(animal.global_position + Vector3(0, 0.8, 0)):
		animal.global_position = _by(me, Vector3(2.0, 0, 2.6))
		_idle = Vector3.INF
	if animal and animal_state == "waiting":
		_hop_about(dt, me)


## Behind you and to one side, never in your sights.
func _beside_me(me: Vector3) -> Vector3:
	var b: Vector3 = game.cam.global_basis.z
	var s: Vector3 = game.cam.global_basis.x
	return _by(me, Vector3(b.x, 0, b.z).normalized() * randf_range(1.0, 4.0) + Vector3(s.x, 0, s.z).normalized() * randf_range(3.5, 5.5) * (1.0 if randf() < 0.5 else -1.0))


## A kangaroo doesn't stand about: she bounds after you, and hops here and there while you're busy.
func _hop_about(dt: float, me: Vector3) -> void:
	var far: float = animal.global_position.distance_to(me)
	_idle_t -= dt
	if far > 7.5:
		if _idle == Vector3.INF or _idle.distance_to(me) > 5.0:
			_idle = _beside_me(me)
			_idle_way = level.path(animal.global_position, _idle)
			_idle_i = 1
	elif (_idle_t <= 0.0 or far < 3.0 and _idle_t < 7.0 and game.near_camera(animal.global_position, 6.0)) and _idle == Vector3.INF:
		var close := _idle_t > 0.0             # right in front of you: out of the way
		_idle_t = randf_range(4.0, 9.0) if not close else 9.0
		if close or randf() < 0.5:
			_idle = _beside_me(me)
			_idle_way = level.path(animal.global_position, _idle)
			_idle_i = 1
	var v := 0.0
	if _idle != Vector3.INF:
		while _idle_i < _idle_way.size() and Vector2(_idle_way[_idle_i].x - animal.global_position.x, _idle_way[_idle_i].z - animal.global_position.z).length() < 0.7:
			_idle_i += 1
		if _idle_i >= _idle_way.size():
			_idle = Vector3.INF
		else:
			var d: Vector3 = _idle_way[_idle_i] - animal.global_position
			d.y = 0.0
			v = 6.0 if far > 7.5 else 3.4
			animal.global_position += d.normalized() * v * dt
			animal.global_position.y = lerpf(animal.global_position.y, level.ground_at(animal.global_position.x, animal.global_position.z), minf(1.0, dt * 10.0))
			animal.rotation.y = lerp_angle(animal.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 6.0))
	animal_does = {"speed": v} if v > 0.0 else {"hop": _idle_t > 0.0 and fmod(_idle_t, 3.1) < 0.5, "alert": true}


func _auto() -> Vector3:
	if game.clock > _auto_kick and step in [2, 3, 5] and animal_state == "waiting" and _hop_t <= 0.0:
		_auto_kick = game.clock + 1.0
		var near: Array = game.foes().filter(func(u): return u.brain and u.global_position.distance_to(game.me.global_position) < 35.0 and absf(u.global_position.y - game.me.global_position.y) < 1.5)
		if not near.is_empty():
			_auto_kick = game.clock + 14.0
			_go_and_kick(near[randi() % near.size()])
	match step:
		2:
			for i in 2:
				if game.uses.any(func(u): return str(u["id"]) == "crane%d" % i):
					return _spot("crane%d" % i)
		3:
			return _spot("quay") if _phase == 0 else _by(_spot("quay"), Vector3(-3, 0, 2))
		4:
			return _auto_bombs(_by(_spot("quay")), _spot("quay"))
		5:
			return _spot("exit") if _phase == 2 else _spot("safe")
	return Vector3.INF
