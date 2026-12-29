extends "res://scripts/line/mission_base.gd"
## (2026-12-29, the owner: "add some bad guys at the top? Like 8 on each crane and your team has to storm up and radio sounds like 'they have the
## high ground', 'be careful they have a tactical advantage'": see "the cranes" below.)
## Mission 9, Container Port: in by patrol boat under the great bridge, through a maze of steel boxes, up the cranes (each can let
## a container fall on whatever is under it), hold the quay, send Matilda the kangaroo to the fuel tanks, and get aboard the
## Admiral's ship before it leaves. New here: cranes, containers that fall, the fastest delivery in Australia (F).

const POUCH_REST := 14.0

var quokkas: Node3D                 # they bring you grenades while you hold the quay (quokkas.gd)
var toys: Node3D                    # and whom you let out of the boxes before that (toy_box.gd)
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
var _kick_since := 0.0
var _kick_t := -1.0               # since she began
var _kick_path_t := 0.0
var _rest_of := POUCH_REST
var _auto_kick := 0.0                # (the test player)


func shared() -> Array:
	return ["_hop_t", "_rest_of"]


func shows() -> Array:
	return ["_quokkas_come", "_toys_come", "_let_out", "_toy_film", "_gift_film"]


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
			title = "Storm the two cranes"
			hint = "Eight of them on top of each. Get under it, up the stairs, and take it."
			_guards("maze", ["e_rifle", "e_storm", "e_rifle", "e_armor", "e_storm"])
			_houses("maze", 2, _spot("pier"), ["e_rifle", "e_sniper", "e_storm"])
			put_animal("kangaroo", "Matilda", _by(_spot("pouch")), PI)
			for i in 2:
				_man_crane(i)
			say("sniper", "Look up. Eight of them on top of that crane. They have the high ground!", "b1", _spot("crane0"), 0.9)
			say("hq", "All call signs, be careful. They have a tactical advantage up there. Get under the crane: they can't shoot straight down.", "b1b", _spot("crane_door0"), 0.7)
		3:
			_check = _by(_spot("quay"))
			title = "Take the quay"
			hint = "The open place between the ship and the boxes."
			aim = _spot("quay")
			aim_name = "Quay"
			_hold = 0.0
			_wave = 0
			_guards("quay", ["e_rifle", "e_storm", "e_rifle"])
			say("sniper", "Three boxes on that quay say TOYS. One of them just moved.", "t0", _spot("quay"), 0.6)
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
		_crane = [PULLED, PULLED]
		put_animal("kangaroo", "Matilda", _by(_spot("pouch")), PI)
	if n >= 5:
		for t in _targets["tank"]:
			drop_target(t, false)


func _run(dt: float, me: Vector3) -> void:
	var n := _left()
	_matilda(dt, me)
	if quokkas == null and step >= 3:
		all_do("_quokkas_come")
	if quokkas:          # from the moment you've let their friends out; later, too, when you've run out
		quokkas.on = step == 3 and _open >= 3 and (_phase == 1 and _t > 3.0 or _phase == 2) or step == 4 and game.me.grenades < 2
		quokkas.play = step == 3 and _open >= 1 and _phase in [1, 3] or step == 4
	if toys == null and step >= 2:
		all_do("_toys_come")
	if toys and step >= 4 and _open < 3:          # (begun later than that: they've been let out long ago)
		for i in 3:
			if not toys.gone[i]:
				all_do("_let_out", [i, _open, false])
				_open += 1
	if step in [2, 4, 5]:
		_flush(dt, n)
	match step:
		1:
			_count_left()
			aim = _spot("pier")
			aim_name = "Pier"
		2:
			_cranes(me)
		3:
			tasks = [["Take the quay", _phase > 0, ""], ["Break open the TOYS boxes: %d of 3" % _open, _open >= 3, "somebody is knocking in there" if _phase == 1 and _open < 3 else ""], ["Hold the quay", false, "the quokkas bring you grenades" if _open >= 3 else ""]]
			if _phase == 1 and _open < 3:
				_open_boxes(me)
				return
			hold_place(dt, me, {"at": _spot("quay"), "name": "quay", "won": "The quay is yours!", "check": _by(_spot("quay")), "fall": "the boxes",
				"then": COMING if _open >= 3 else "Listen... is somebody knocking?",
				"lines": ["Is there anybody in those boxes who ISN'T a soldier?", "One more. The ship's horn just went."],
				"ready": func() -> void: say("medic", "Shh. Do you hear that? Somebody's knocking.", "t1", Vector3.INF, 0.8)},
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
		_crane[i] = PULLED
		game.bank.play("door/metal_open", u["pos"], 6.0, 0.7)
		act("fell", [id])
		var p := _spot("drop%d" % i)
		_later.append([1.3, p + Vector3(0, 0.8, 0)])
		_later.append([1.5, p + Vector3(2.5, 0.8, 1.0)])
		game.hud.banner("Look out below!", "One crane to go." if _crane[1 - i] != PULLED else "Now the quay.")
		say("heavy", ["Oops.", "It said fragile on it. Not any more."][i], "", p)
	elif id.begins_with("toys"):
		game.uses.erase(u)
		_box_open(int(id.right(1)))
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


# ---- 3: the boxes that say TOYS (the owner, 2026-12-29: "the quokka bringing stuff didn't seem clear... maybe for the story they break open
# containers that are being used to illegally export their marsupial friends for evil means and save them at the port"). When the quay is yours it's
# quiet, and somebody knocks. Nobody comes before all three are open: no hurry. Then he wants his boxes back, and the quokkas help you to keep them.
const COMING := "They come out of the maze, along the quay, and down from the ship."

var _open := 0                         # so many of the three are open
var _asked := false
var _wait_t := 0.0
var _visit := Vector3.INF             # whom Matilda is with for a moment
var _visit_until := -1.0
var _gift_shown := false
var _card_t := -1.0                    # the quokkas' own card: since when it's their turn (every computer by itself)


func _toys_come() -> void:
	toys = (load("res://scripts/line/toy_box.gd") as GDScript).new()
	toys.name = "ToyBoxes"
	game.add_child(toys)
	toys.setup(game)


func _let_out(i: int, k: int, show: bool) -> void:
	if toys == null:
		_toys_come()
	level.open_toys(clampi(i, 0, 2), show)
	toys.out(clampi(i, 0, 2), clampi(k, 0, 2), show)


func _open_boxes(me: Vector3) -> void:
	if not _asked:
		_asked = true
		_wait_t = 0.0
		say("engineer", "It's the boxes that say TOYS. Toys don't knock.", "t2", Vector3.INF, 0.8)
		say("hq", "All call signs, Home Plate. Open those boxes. All three.", "t3", Vector3.INF, 0.7)
		for i in 3:
			if not toys.gone[i]:
				game.uses.append({"id": "toys%d" % i, "pos": (level.spots["toys"][i][0] as Vector3) + Vector3(0, 0.8, 0), "r": 2.2, "text": "Hold E: break the lock", "secs": 1.4, "mark": "TOYS?", "job": "somebody's in there: hold E"})
	_t = 0.0                               # (nobody comes yet)
	_wait_t += get_physics_process_delta_time()
	title = "Let them out!"
	hint = "Somebody is knocking in the three TOYS boxes. Hold E at the doors."
	counter = ""
	progress = -1.0
	var best := INF
	for i in 3:
		var p: Vector3 = level.spots["toys"][i][0]
		if not toys.gone[i] and p.distance_to(me) < best:
			best = p.distance_to(me)
			aim = p + Vector3(0, 0.8, 0)
			aim_name = "Somebody's in there!"
	if _wait_t > 40.0:
		_wait_t = 0.0
		say("medic", ["They're still knocking. Hold E at the doors.", "Look for the gold marks. Somebody wants out."][randi() % 2], "", aim)


func _box_open(i: int) -> void:
	var k := _open
	_open += 1
	_wait_t = 0.0
	var s: Array = level.spots["toys"][i]
	var who: Node = by()
	game.bank.play("door/metal_open", s[0], 6.0, 1.15)
	all_do("_let_out", [i, k, true])
	game.safe_until[who.uid] = game.clock + 8.0
	all_do("_toy_film", [int(who.uid), i, k], false)
	_later_say(k, s[0])
	if k == 1 and animal and animal_state == "waiting":          # her big sister is there at once
		_visit = _by((s[0] as Vector3) + (s[1] as Vector3) * 2.6, Vector3(0.6, 0, 0.4))
		_visit_until = game.clock + 11.0
		animal.global_position = _by((s[0] as Vector3) + (s[1] as Vector3) * 7.0)
		_idle = Vector3.INF
	if _open >= 3:
		_t = 0.0
		title = "Hold the quay"
		hint = COMING
		aim = _spot("quay") + Vector3(0, 1.4, 0)
		aim_name = "Quay"


func _later_say(k: int, p: Vector3) -> void:
	match k:
		0:
			say("medic", "Quokkas! A whole box full of quokkas!", "o1", p, 0.9)
			say("hq", "Nobody may take a quokka out of Australia. The Admiral steals animals and sells them far away.", "o1b", p, 0.8)
			say("heavy", "He put THAT in a box? Now I'm angry.", "o1c", p, 0.6)
		1:
			say("engineer", "That's Tilly! Matilda's little sister! So that's why she came with us.", "o2", p, 0.9)
			say("heavy", "And that's why she kicks so hard.", "o2b", p, 0.6)
		2:
			say("sniper", "All out. And one of them slept through the whole thing.", "o3", p, 0.9)
			say("hq", "The rangers will take them home. But the Admiral wants his boxes back, and he's sending everybody. Hold that quay!", "h1", Vector3.INF, 0.8)
			say("medic", "Look! The quokkas want to help. They're bringing us things!", "o3b", Vector3.INF, 0.8)


const OUT := ["Quokkas! They were going to be sold far away!", "Wallabies! And Matilda's little sister, Tilly!", "A wombat! And a koala, fast asleep."]

## Whoever opened it sees them come out, from close by; the others read who it was.
func _toy_film(uid: int, i: int, k: int) -> void:
	k = clampi(k, 0, 2)
	if game.me == null or uid != int(game.me.uid) or not game.me.active() or game.auto and not Settings.has_arg("farewell") or toys == null or toys.star(i) == null:
		print("LINE a friend let them out: ", OUT[k])
		game.hud.banner(OUT[k], ["Two more boxes to go.", "One more box to go.", "Everybody's out!"][k])
		return
	var s: Array = level.spots["toys"][clampi(i, 0, 2)]
	var way: Vector3 = s[1]
	var look: Vector3 = (s[0] as Vector3) + way * 1.5 + Vector3(0, 0.42, 0)
	game.hud.helper.watch_from(toys.star(i), _good_seat(look, way, [0.30, -0.30, 0.55, -0.55, 0.9, -0.9], 4.4, 1.0), look, 6.0, OUT[k])


## A place for the camera, `far` from there, turned so far (radians) from the way `along`: the first one with nothing in between.
func _good_seat(look: Vector3, along: Vector3, turns: Array, far: float, up: float) -> Vector3:
	for a: float in turns:
		var p := look + along.rotated(Vector3.UP, a) * far + Vector3(0, up, 0)
		if game.clear_line(look, p) and game.clear_line(look + Vector3(0, 0.3, 0), p + Vector3(0, 0.3, 0)):
			return p
	return look + along.rotated(Vector3.UP, turns[0]) * far * 0.6 + Vector3(0, up, 0)


## The first quokka that stands before you with something in its paws (quokkas.gd): while it's quiet you see it from close by.
func first_gift(i: int, who: Node) -> void:
	if _gift_shown or step != 3 or _phase != 1:
		return
	_gift_shown = true
	quokkas.wait_till = game.clock + 3.7
	game.safe_until[who.uid] = game.clock + 6.0
	all_do("_gift_film", [int(who.uid), i], false)


func _gift_film(uid: int, i: int) -> void:
	if game.me == null or uid != int(game.me.uid) or game.auto and not Settings.has_arg("farewell") or quokkas == null or i < 0 or i >= quokkas.list.size():
		return
	var n: Node3D = quokkas.list[i]["node"]
	var look := n.global_position + Vector3(0, 0.34, 0)
	var f := -n.global_basis.z.normalized()          # (it looks at you: from the side you see its face and its paws)
	game.hud.helper.watch_from(n, _good_seat(look, f, [0.75, -0.75, 1.1, -1.1, 1.6, -1.6, 0.4, -0.4], 1.75, 0.16), look, 3.6, "A present, because you let them out!")


## Is it the quokkas' turn to say what they're for? From the first one that comes with something, till their card has been there.
func _their_card() -> bool:
	if quokkas == null or step < 3:
		return false
	var h: Node = game.hud.helper
	if _card_t < 0.0:
		if quokkas.list.any(func(q): return q["node"].visible and q["grenade"].visible and q["node"].global_position.distance_to(game.me.global_position) < 14.0):
			_card_t = game.clock
		return false
	return h.showing == "quokka" and h.meeting() or not h.has_met("quokka") and game.clock - _card_t < 45.0 and h.film.is_empty()


# ---- 2: the cranes. Eight of Scorn's people hold each: two shoot from the windows, the others keep low, and three of those come down the
# stairs to meet you. They stay up there, and they can't
# shoot straight down. Your team goes up with you, the gunner in front. Only when nobody's left up there the lever is yours.
# All sixteen are there from the start, once: nobody ever comes back up there (the owner: "don't make a bunch of people respawn up there"),
# not even when you have to start again. The other crane's crew only joins in when you come near, hit one of them, or are done with the first.
enum { EMPTY, HELD, TAKEN, PULLED }
const CREWS := [["e_rifle", "e_sniper", "e_armor", "e_mg", "e_rifle", "e_storm", "e_rifle", "e_rifle"], ["e_mg", "e_rifle", "e_armor", "e_rifle", "e_storm", "e_rifle", "e_storm", "e_rifle"]]
const AHEAD := {"heavy": 1.7, "rifleman": 0.7, "engineer": -1.1, "medic": -2.0, "sniper": -2.9}          # how much higher than you each of them is on the stairs

var _crane := [EMPTY, EMPTY]
var _crew := [[], []]
var _joins := [false, false]           # that crew is in the fight
var _alarm := [false, false]           # somebody is on its stairs
var _storm_h := -9.0
var _storm_t := 0.0
var _sent_up: Array = []


var _crew_was := [0, 0]


func _man_crane(i: int) -> void:
	if _crane[i] != EMPTY:                 # once and never again
		return
	_crane[i] = HELD
	var l: Array = level.spots.get("perch%d" % i, [])
	for k in l.size():
		var u := _put(CREWS[i][k % 8], "post", l[k][0], l[k][1])
		u.set_meta("perch", k)
		u.brain.low = true
		_mine.erase(u)                     # they're counted here, and nobody calls them down (_flush)
		_crew[i].append(u)
	_crew_was[i] = _crew[i].size()


## From the ground your squad has no clean shot at the people on top: somebody has to go up there. On the stairs it has. (You can try from anywhere.)
func no_shot(who: Node, at_: Node) -> bool:
	if step != 2 or who.is_player:
		return false
	for i in 2:
		if at_ in _crew[i]:
			return level.on_crane(who.global_position) != i or who.global_position.y < _spot("crane_door%d" % i).y + 1.0
	return false


## Nobody else comes up behind you: whoever is on the quay stays on the quay. (They ran after you, and it looked as if new ones had come.)
func may_go(u: Node, where: Vector3) -> Vector3:
	var foot := _spot("crane_door0").y
	if where.y < foot + 1.2 or u in _crew[0] or u in _crew[1]:
		return where
	var i: int = level.on_crane(where)
	if i < 0:                               # beside you, in the air: the nearest place to stand on may be the stairs
		i = level.on_crane(level.near(where))
		if i < 0 or level.near(where).y < foot + 1.2:
			return where
	return _by(_spot("crane_door%d" % i), Vector3(5.0 + u.uid % 4, 0, float(u.uid % 7) - 3.0))


func keeps(u: Node) -> bool:
	return step == 2 and (u in _crew[0] or u in _crew[1])


## You're on the stairs: three of them come down to meet you, one to each of the upper landings.
func _come_down(i: int) -> void:
	var l: Array = level.spots.get("landing%d" % i, [])
	for u in _crew[i]:
		var k := int(u.get_meta("perch")) - 5
		if k >= 0 and k < l.size() and u.brain:
			u.brain.post = l[k][0]
			u.brain.post_look = l[k][1]
			u.brain.alert(_spot("crane_door%d" % i), false)


func _up_there(i: int) -> Array:
	_crew[i] = _crew[i].filter(func(u): return is_instance_valid(u) and u.alive and not u.is_queued_for_deletion())
	return _crew[i]


func _cranes(me: Vector3) -> void:
	var name_ := func(i: int) -> String: return "Crane %d" % (i + 1)
	# where to: the one you're on, one with a lever waiting, or the nearest
	var at_ := 0 if _crane[1] == PULLED or _crane[0] != PULLED and me.distance_to(_spot("crane_door0")) < me.distance_to(_spot("crane_door1")) else 1
	var on: int = level.on_crane(me)
	tasks = []
	for i in 2:
		var n := _up_there(i).size()
		var door := _spot("crane_door%d" % i)
		if _crane[i] == HELD and not _joins[i] and (_crane[1 - i] == PULLED or n < _crew_was[i] or game.people().any(func(u): return Vector2(u.global_position.x - door.x, u.global_position.z - door.z).length() < 62.0)
				or _crew[i].any(func(u): return u.hp < u.max_hp)):
			_joins[i] = true
			if _crane[1 - i] == PULLED:
				say("sniper", "The other crane is still theirs. Eight of them, and they've seen what we did to this one.", "b3", _spot("crane%d" % i), 0.8)
				say("medic", "They have the high ground AGAIN? Can't they stand on the low ground for once?", "b3b", _spot("crane%d" % i))
		var inside: bool = game.people().any(func(u): return level.on_crane(u.global_position) == i and u.global_position.y > door.y + 0.8)
		if inside and not _alarm[i] and _crane[i] == HELD:
			_alarm[i] = true
			_come_down(i)
		for u in _crew[i]:
			if u.brain == null:
				continue
			u.brain.mode = "post"          # nobody wanders off
			# only the two at the windows shoot at you from the start; the others wait for whoever comes up (or until they're hit)
			# (those two duck and pop up in turn: from the ground you see them for two seconds, then for three you don't)
			var k := int(u.get_meta("perch"))
			u.brain.low = not _joins[i] or not _alarm[i] and (k > 1 and u.hp >= u.max_hp or k < 2 and fmod(_t + 2.6 * k, 5.2) > 2.2)
		if _crane[i] == HELD and n == 0:
			_taken(i)
		tasks.append(["Storm crane %d" % (i + 1), _crane[i] >= TAKEN, ("%d of 8 left, stairs in its leg" % n if on == i or on < 0 and i == at_ else "%d of 8 left" % n) if _crane[i] == HELD else ""])
		tasks.append(["Pull its lever", _crane[i] == PULLED, "the big red one in the cabin" if _crane[i] == TAKEN else ""])
	if _crane == [PULLED, PULLED]:
		_send_down()
		_begin(3)
		return
	for i in 2:
		if _crane[i] == TAKEN and on != 1 - i or on == i and _crane[i] != PULLED:
			at_ = i
	var held: bool = _crane[at_] != TAKEN
	aim = _spot("crane_door%d" % at_) if held and on != at_ else _spot("crane%d" % at_)
	aim_name = name_.call(at_) + (": the stairs" if held and on != at_ else "" if held else ": the lever")
	counter = "%s: %d of 8 left" % [name_.call(at_), _crew[at_].size()] if held and _crane[at_] == HELD and (on == at_ or _crew[at_].size() < 8) else ""
	_storm(on if on >= 0 and _crane[on] == HELD else -1)
	if _t > 12.0 and on < 0 and _crane[at_] == HELD and _joins[at_]:
		say("sniper", "I've got no clean shot from down here. We have to go up.", "b4", aim, 0.6)
	_crane_talk()
	if on < 0 and (_t > 26.0 and game._heat < 0.3 or _t > 70.0):          # not while everybody is on the stairs
		say("engineer", "This is Matilda. She has a pouch, and I have bomb packs. We've talked.", "b2", _spot("pouch"))
		say("engineer", "That quay used to be her meadow. She wants it back.", "b2b", _spot("pouch"))


func _taken(i: int) -> void:
	_crane[i] = TAKEN
	_send_down()
	game.uses.append({"id": "crane%d" % i, "pos": _spot("crane%d" % i), "r": 2.4, "text": "Hold E: pull the lever", "secs": 1.6, "mark": "Crane %d: the lever" % (i + 1), "job": "climb up, hold E"})
	game.hud.banner("Crane %d is yours!" % (i + 1), "Now the big red lever in the cabin.")
	Sfx.music_sting("capture")
	if _crane[1 - i] >= TAKEN:
		say("sniper", "That was the last of them. Nobody's above us any more.", "b5b", _spot("crane%d" % i))
	else:
		say("sniper", "Crane's clear! Now WE have the high ground.", "b5", _spot("crane%d" % i), 0.6)
		say("sniper", "From up here you see the whole maze. And you can drop things.", "b6", _spot("crane%d" % i))


## Your team goes up the stairs with whoever of you is highest, as long as somebody up there is still shooting. (What you've ordered with X counts more.)
func _storm(i: int) -> void:
	if i < 0:
		_send_down()
		return
	var top: Node = null
	for u in game.people():
		if u.active() and level.on_crane(u.global_position) == i and (top == null or u.global_position.y > top.global_position.y):
			top = u
	var floor_y: float = level.crane_stairs(i, 0.0).y
	if top == null:
		_send_down()
		return
	var h: float = top.global_position.y - floor_y
	if h > 26.8:                           # you're at the door: now everybody fights as they like
		_send_down()
		return
	if absf(h - _storm_h) < 0.8 and game.clock - _storm_t < 2.5:
		return
	_storm_h = h
	_storm_t = game.clock
	var roof := 27.0                       # nobody runs past somebody who's still shooting
	for u in _crew[i]:
		var up: float = u.global_position.y - floor_y
		if up > h - 0.5:
			roof = minf(roof, up - 1.5)
	for s in game.squad():
		if s.is_player or s.brain == null or not s.active() or game.orders.active.has(game.orders.team_of(s.kit_id)):
			continue
		var to: float = clampf(h + float(AHEAD.get(s.kit_id, -1.0)), 0.2, maxf(0.2, maxf(roof, h - 0.6)))
		var p: Vector3 = _by(level.crane_stairs(i, to))
		s.brain.send(p, (level.crane_stairs(i, to + 1.2) as Vector3) - p)
		if not s in _sent_up:
			_sent_up.append(s)


func _send_down() -> void:
	for s in _sent_up:
		if is_instance_valid(s) and s.brain:
			s.brain.recall()
	_sent_up.clear()
	_storm_h = -9.0


func _crane_talk() -> void:
	for i in 2:
		if _crane[i] != HELD:
			continue
		var second := "2" if _crane[1 - i] == PULLED else ""
		var n: int = _crew[i].size()
		for u in game.people():
			var up: float = u.global_position.y - _spot("crane_door%d" % i).y
			if level.on_crane(u.global_position) == i:
				if up > 0.8:
					say("hq", ("%s hostile%s detected at the top of the crane. Take them down!" if second == "" else "%s hostile%s detected at the top of this one, too. Take them down!") % [
						str(game.calls.NUMBERS[clampi(n, 1, 10)]).capitalize(), "" if n == 1 else "s"], "count" + second, _spot("crane%d" % i), 0.8)
					say("heavy", "Up the stairs! Go, go, go!" if second == "" else "Up again! Go! Go! GO!", "up" + second, Vector3.INF, 1.0)
					if n > 4:
						say("sniper", "They're coming down to meet us! Watch the landings!" if second == "" else "Landings! They're on the landings again!", "down" + second, Vector3.INF, 0.9)
				if up > 12.5:
					say("medic", "Halfway! Don't stop now!" if second == "" else "Halfway. My legs want a word with you.", "half" + second, Vector3.INF, 0.8)
			elif n > 0 and game.clock - u.last_hit_t < 0.4 and _crew[i].any(func(e): return e.uid == u.last_shooter):
				game.tip_for(u.uid, "crane", "They're shooting from the crane. Run under it: they can't shoot straight down. The stairs are inside its leg.", 9.0)
				say("heavy", "They've got us from above! Get under that crane!" if second == "" else "Same trick again: get under it!", "above" + second, _spot("crane_door%d" % i), 1.0)
		if n == 4 and _joins[i]:
			say("sniper", "Four down, four to go! Keep pushing!" if second == "" else "Half of them are gone! Keep going up!", "four" + second, _spot("crane%d" % i), 0.8)
		elif n == 1:
			say("sniper", "One left up there!", "one" + second, _spot("crane%d" % i), 0.7)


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
	var names := []
	if toys and step == 3 and _phase < 2:
		for i in 3:
			if toys.knocking(i):
				names.append([level.props["toys"][i], "Knock, knock, knock!", 3.7, ""])
		for a in toys.list:
			if str(a["name"]) != "" and a["state"] in ["out", "glad"]:
				names.append([a["node"], a["name"], 0.95 if a["kind"] == "kangaroo" else 0.75, ""])
	if quokkas:
		for q in quokkas.list:
			if q["node"].visible and q["grenade"].visible:
				names.append([q["node"], "A GRENADE FOR YOU", 0.66, "walk up to me", true])
	d["more"] = names
	if _their_card():
		d.merge({"kind": "quokka", "name": "The quokkas", "f": false, "ready": false, "busy": false, "now": "bring you grenades", "wait": 0.0, "of": 0.0, "did": "grenades brought: %d" % quokkas.given, "card": true, "meet": true}, true)
		return d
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
	return is_instance_valid(_kick_at) and u == _kick_at or step == 2 and (not _joins[0] and u in _crew[0] or not _joins[1] and u in _crew[1])          # (nor does it start a fight with the other crane)


## F on a soldier: she's over there in three hops, back on her tail, and both feet in his chest. (Until 2026-12-27 she had nothing to do before
## the fuel tanks, and F only complained.)
func _go_and_kick(him: Node) -> void:
	_sent_by = by()
	if level.on_crane(him.global_position) >= 0 and him.global_position.y > _spot("quay").y + 2.0:          # she'd stand under him for ever, and everybody would leave him to her
		game.hud.note("Matilda doesn't climb cranes. The ones up there are yours!")
		return
	if animal.global_position.distance_to(_sent_by.global_position) > 12.0:
		animal.global_position = _by(_sent_by.global_position, Vector3(1.6, 0, 1.4))
	var way: PackedVector3Array = level.path(animal.global_position, him.global_position)
	if way.size() < 2 or way[-1].distance_to(him.global_position) > 2.6:
		game.hud.note("Matilda can't get to him from here")
		return
	_kick_at = him
	_kick_since = game.clock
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
	if game.clock - _kick_since > 12.0:          # she can't get to him: he's everybody's again
		_kick_at = null
		animal_state = "waiting"
		_hop_t = 2.0
		return
	if not is_instance_valid(_kick_at) or not _kick_at.alive:          # somebody was quicker: the next one, or home
		_kick_at = null
		for u in game.foes():
			if is_man(u) and u.global_position.distance_to(animal.global_position) < 14.0 and absf(u.global_position.y - animal.global_position.y) < 1.5:
				_kick_at = u
				_kick_since = game.clock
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
	var up: int = level.on_crane(me)
	if up >= 0 and me.y > _spot("crane_door%d" % up).y + 1.5:          # she waits for you at the bottom
		me = _by(_spot("crane_door%d" % up), Vector3(2.5, 0, 1.0))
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
	if game.clock < _visit_until:
		me = _visit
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
				if _crane[i] != PULLED:
					return _spot("crane%d" % i)
		3:
			if _phase == 1 and toys and toys.gone.has(false):          # (a friend's computer doesn't count them, but it sees which are open)
				var open_: Array = range(3).filter(func(i: int) -> bool: return not toys.gone[i])
				open_.sort_custom(func(a: int, b: int) -> bool: return (level.spots["toys"][a][0] as Vector3).distance_to(game.me.global_position) < (level.spots["toys"][b][0] as Vector3).distance_to(game.me.global_position))
				return level.spots["toys"][open_[0]][0]
			return _spot("quay") if _phase == 0 else _by(_spot("quay"), Vector3(-3, 0, 2))
		4:
			return _auto_bombs(_by(_spot("quay")), _spot("quay"))
		5:
			return _spot("exit") if _phase == 2 else _spot("safe")
	return Vector3.INF
