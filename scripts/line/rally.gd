extends Node3D
## The last half minute before the jets, level 13 (the owner's own scene, 2027-01-02): "you're fighting that giant army with your team of humans. About 30
## seconds before air support all the team members but you get hit and go down. You're getting overrun and need to find cover. Then you press B and the
## kangaroo kicks a demo charge into the crowd, direct hit. Then there is GET TO FLASH!!!, you hit F on Flash and he takes your gun in position 2, you pull
## out your pistol, shoot some more people, then the quokkas bring your grenades, you throw a lot of grenades, like 3 refills. Flash is shooting many the
## whole time, with some cut scenes to him with the gun. The whole time gorillas are also taking grenades from quokkas and raining them down. Air support
## comes in... after air support that dog gets your human team up and they get back to the chopper."
##   setup(game, mission)    begin()    tick(dt)          the host decides; stage is shared (mission_fortress.shared), so every computer knows where we are
##   pressed_b(who), pressed_f(who)          somebody has pressed B or F: true = that was for us
##   stays_down(u)           one of your team who only the dog gets up            spares(u)   nothing worse may happen to that one now
##   wake()                  after the jets: Bruno goes round                     clear()     everybody off the pad (the goodbye has its own animals)
## Nobody can get stuck in it: who doesn't press B or F for a while sees it happen by itself, and you can't go down yourself until the jets are here.

const Animals := preload("res://scripts/battle/models_animal.gd")
const Quokkas := preload("res://scripts/line/quokkas.gd")
const Men := preload("res://scripts/line/soldier_model.gd")
const MenGuns := preload("res://scripts/line/soldier_guns.gd")
const G := preload("res://scripts/line/guns.gd")
enum {OFF, HIT, BOMB, FLASH, THROW, OVER, WAKE, DONE}

const FLIES := 1.35                  # seconds the demo charge is in the air
const KICKS := 0.30                  # and until her feet are there (models_animal_kangaroo.gd)
const REFILL := 4                    # grenades in one quokka's delivery
const ENOUGH := 12                   # three refills thrown: that's it (each of you)
const LONGEST := 27.0
const CRATE := 0.42
const GRIP := Vector3(0.060, 0.470, -0.190)          # where the gun sits in Flash's hands (models_animal_flash.gd, st.gun)
const NEIGHBOUR := [1, 0, 0, 4, 3]   # he covers the road next to yours

var game: Node
var m: Node
var stage := OFF
var t := 0.0
var thrown := 0                      # grenades of yours that have gone off since the quokkas came
var flash_got := 0                   # so many has he stopped
var quokkas: Node3D
var helpers: Array = []              # quokkas who only bring theirs to the gorillas: {node, st, grenade, ape, at}
var _down: Array = []                # your team, one after the other
var _next_down := 0
var _k := 0                          # which road
var _cover := Vector3.ZERO
var _roo := Vector3.ZERO
var _sloth := Vector3.ZERO
var _kick_t := -1.0
var _pack: Node3D
var _pack_from := Vector3.ZERO
var _pack_to := Vector3.ZERO
var _pack_t := -1.0
var _gun: Node3D                     # yours, in Flash's hands
var _gun_id := "rifle"
var _muzzle: Marker3D
var _burst := 0
var _shot_t := 0.0
var _aim_at := Vector3.INF
var _kill_t := 0.0
var _in_air: Array = []              # the gorillas' grenades: {node, from, to, t, long}
var _came := false
var _shown := false
var _way_t := 0.0
var _help := 0.0
var _said := {}
var _told := 0


func setup(g: Node, mission: Node) -> void:
	game = g
	m = mission
	quokkas = Quokkas.new()
	quokkas.name = "Quokkas"
	add_child(quokkas)
	quokkas.gift = REFILL
	quokkas.every = 1.6
	quokkas.quiet = true
	quokkas.setup(g)
	for i in 4:
		var n: Node3D = Animals.build("quokka", i % maxi(1, Animals.variants("quokka")))
		add_child(n)
		n.visible = false
		var gr: Node3D = quokkas._grenade()
		var paws := n.find_child("Paws", true, false) as Node3D
		(paws if paws else n).add_child(gr)
		helpers.append({"node": n, "st": {"speed": 0.0, "carry": true}, "grenade": gr, "ape": i, "at": Vector3.ZERO})
	if g.wire:
		g.wire.cast("rally", self)
		g.wire.cast("rally_quokkas", quokkas)


## With friends (wire.gd): the host's ones hop, the others' only look like it.
func cast() -> Array:
	return helpers.map(func(h): return [h["node"], h["st"]])


func play(i: int, doing: Dictionary, dt: float, sp: float) -> void:
	doing["speed"] = sp
	helpers[i]["grenade"].visible = doing.get("carry", false) == true
	Animals.animate(helpers[i]["node"], doing, dt)


func on() -> bool:
	return stage > OFF and stage < WAKE


## Everybody in here fights for you until the jets come.
func ran() -> bool:
	return stage != OFF


func _people() -> Array:
	return game.people().filter(func(u): return u.active())


func _lead() -> Node:
	return m.lead if is_instance_valid(m.lead) and m.lead.active() else game.me


func _friend(nm: String) -> Dictionary:
	for f in m._friends:
		if f["name"] == nm and is_instance_valid(f["node"]):
			return f
	return {}


func stays_down(u: Node) -> bool:
	return on() and not u.is_player


func spares(u: Node) -> bool:
	if stage == OFF or stage == DONE:
		return false
	return u.team == 1 and not u.is_player and u.downed or u.team == 1 and u.is_player and (u.hp < u.max_hp * 0.42 or m.film())


# ================================================================= where everything happens
## The top of road k, and which way the middle of the pad is from there.
func _top(k: int) -> Array:
	var w: Dictionary = m._horde.ways[k]
	var p: Vector3 = m._horde._on(w, float(w["len"]))[0]
	var d: Vector3 = (m._spot("pad") - p) * Vector3(1, 0, 1)
	return [p, d.normalized()]


func _crowd(k: int, more := 13.0) -> Vector3:
	var w: Dictionary = m._horde.ways[k % m._horde.ways.size()]
	return m._horde._on(w, float(w["len"]) - float(m._horde.line) - more)[0]


func _places(me: Vector3) -> void:
	var best := 1e9
	for k in m._horde.ways.size():
		var d: float = (_top(k)[0] as Vector3).distance_to(me)
		if d < best:
			best = d
			_k = k
	var at: Array = _top(_k)
	var p: Vector3 = at[0]
	var into: Vector3 = at[1]
	var side := into.cross(Vector3.UP)
	_cover = game.level.near(p + into * 9.0)
	best = 1e9
	for c in game.level.covers:
		var q: Vector3 = c["pos"]
		var far := Vector2(q.x - p.x, q.z - p.z).length()
		if absf(q.y - m._spot("pad").y) > 1.2 or far < 5.0 or far > 17.0:
			continue
		var d := q.distance_to(me)
		if d < best:
			best = d
			_cover = q
	_roo = game.level.near(p + into * 3.2 + side * 1.6)
	var o: Array = _top(NEIGHBOUR[_k % NEIGHBOUR.size()])
	_sloth = game.level.near((o[0] as Vector3) + (o[1] as Vector3) * 0.9) + Vector3(0, CRATE, 0)          # (right at the edge, and a bit higher: he's small, and he has to see them)


# ================================================================= 1: your team goes down
func begin() -> void:
	stage = HIT
	t = 0.0
	var me: Vector3 = _lead().global_position
	_places(me)
	for u in game.people():
		if u.downed:
			u.get_up(0.7)
	_down = game.squad().filter(func(u): return not u.is_player)
	_down.sort_custom(func(a, b): return a.kit_id == "heavy" and b.kit_id != "heavy")
	_next_down = 0
	m.all_do("_rally_off", [], false)
	m.tasks = []
	m.progress = -1.0
	m.counter = ""
	m.aim = Vector3.INF
	game.calls.drop(0)


func _knock(u: Node) -> void:
	if not is_instance_valid(u) or not u.alive:
		return
	m.all_do("_rally_hit", [u.global_position], false)
	if u.brain:
		u.brain._leave_cover()
		u.brain.spray = Vector3.INF
	u.armor = 0.0
	u.hp = 0.0
	if not u.downed:
		u._go_down()
	u.bleed = 9999.0                       # (nobody of yours is lost up here: he only can't get up)


## On the radio, and in their own voices: they're down, not silent. now: whatever is being said or waits is old, away with it.
func _say(who: String, text: String, key: String, now := false, at := Vector3.INF) -> void:
	if _said.has(key):
		return
	_said[key] = true
	var nm := "Home Plate"
	for u in game.squad():
		if u.kit_id == who and not u.is_player:
			nm = u.call_sign
	game.calls.drop(0 if now else 1)
	game.calls.say(nm, text, 5, "", 0.0, at, Callable(), 1.0)


func _say_later(secs: float, who: String, text: String, key: String) -> void:
	_after(secs, func() -> void:
		if stage < WAKE:
			_say(who, text, key))


# ================================================================= every step, on the host's computer
func tick(dt: float) -> void:
	if stage == OFF or stage == DONE:
		return
	_apes(dt)
	_helpers(dt)
	_shoot(dt)
	if stage == WAKE:
		_bruno(dt)
		return
	if m.film():                           # while you're watching nothing moves on
		return
	t += dt
	var who := _lead()
	var me: Vector3 = who.global_position
	match stage:
		HIT:
			if _next_down < _down.size() and t > 0.25 + 0.75 * _next_down:
				_knock(_down[_next_down])
				_next_down += 1
				if _next_down == 1:
					_say("heavy", game.both("I'm hit! I'm down!", "I'm out! I'm down!"), "h1", true)
				elif _next_down == _down.size():
					_say("medic", "I'm down, too! I can't get to anybody!", "h2")
			if t > 2.2 and not _said.has("hit"):
				_said["hit"] = true
				m.title = "FIND COVER!"
				m.hint = "Your whole team is down. Get behind something!"
				m.aim = _cover + Vector3(0, 0.6, 0)
				m.aim_name = "Cover"
				game.hud.banner("YOUR TEAM IS DOWN!", "They're coming over the edge. Find cover!")
				_say("sniper", "It's only you now! Find cover!", "h3", true)
				_call_matilda()
			if t > 4.6 and me.distance_to(_cover) < 2.6 or t > 9.5:
				_to_bomb()
		BOMB:
			_face(_friend("matilda"), _crowd(_k), dt)
			if _kick_t < 0.0:
				if t > 13.0:                   # nobody wants to? Matilda does
					_kick(who)
				elif t > 6.0:
					_say("engineer", "B! Press B! She's waiting for you!", "b2", true)
			elif t - _kick_t > 0.4:            # the pictures are over
				_to_flash()
		FLASH:
			var f := _friend("flash")
			if f.is_empty():
				_to_throw(who)
				return
			_face(f, me, dt)
			var far: float = (f["node"] as Node3D).global_position.distance_to(me)
			f["st"]["reach"] = 1.0 if far < 9.0 else 0.0
			f["st"]["wave"] = far >= 9.0
			m.aim = (f["node"] as Node3D).global_position + Vector3(0, 1.3, 0)
			m.counter = "%d m to Flash" % int(far) if far > 3.0 else ""
			if t > 11.0 and far > 6.0 and not _came:          # he can't wait for ever. Nobody saw him move
				_came = true
				_stand(f, game.level.near(me + (_top(_k)[1] as Vector3) * 2.2))
				_say("sniper", "He's coming to YOU! How does he do that?", "f3", true)
			if t > 18.0:
				_take(who)
		THROW:
			_throwing(dt, who)


func _to_bomb() -> void:
	stage = BOMB
	t = 0.0
	_kick_t = -1.0
	m.charges = true                       # (B is lit in the list of buttons, and a friend's B comes to us)
	m.title = "PRESS B!"
	m.hint = "Matilda has a demo charge. B: she kicks it right into them."
	m.aim = _roo + Vector3(0, 1.9, 0)
	m.aim_name = "Matilda: press B"
	game.hud.banner("PRESS B!", "Matilda kicks a demo charge into the crowd.", true)
	_say("engineer", "Matilda has my demo charge! Press B, and she kicks it!", "b1", true, _roo)
	_apes_go()


## She comes from behind you, and her feet are at the charge when you've read what it says.
func _call_matilda() -> void:
	var f := _friend("matilda")
	m.all_do("_rally_pack", [_roo + (_top(_k)[1] as Vector3) * -0.95], false)
	if f.is_empty():
		return
	var n: Node3D = f["node"]
	var into: Vector3 = _top(_k)[1]
	n.global_position = game.level.near(_roo + into * 13.0)
	f["st"] = {"speed": 0.0, "alert": true}
	f["way"] = PackedVector3Array([_roo])
	f["i"] = 0


func pressed_b(who: Node) -> bool:
	if stage != BOMB:
		return false
	if _kick_t < 0.0 and t > 0.3:
		_kick(who)
	return true


func _kick(who: Node) -> void:
	_kick_t = t
	m.charges = false
	var f := _friend("matilda")
	var to := _crowd(_k, 11.0)
	var from := _roo - (_top(_k)[1] as Vector3) * 0.95
	if not f.is_empty():
		var n: Node3D = f["node"]
		n.global_position = _roo
		f["way"] = PackedVector3Array()
		n.rotation.y = atan2(-(to - _roo).x, -(to - _roo).z)
		f["st"]["kick"] = true
	m.all_do("_rally_kick", [from, to], false)
	var into: Vector3 = _top(_k)[1]
	var side := into.cross(Vector3.UP)
	m._all_film([[1.15, _roo + side * 3.3 - into * 1.3 + Vector3(0, 1.0, 0), _roo + Vector3(0, -0.75, 0) - into * 0.4, 52.0],
		[3.5, _crowd(_k, -2.0) + side * 9.0 + Vector3(0, 5.0, 0), to + Vector3(0, -1.2, 0), 56.0]])
	_after(KICKS + FLIES, _bang.bind(who, to))
	m.title = ""
	m.hint = ""
	m.aim = Vector3.INF
	m.all_do("_rally_quiet", [], false)


func _after(secs: float, what: Callable) -> void:
	get_tree().create_timer(secs, true, true).timeout.connect(func() -> void:
		m._loud(true)                      # (with friends: what's said here is heard by everybody)
		what.call()
		m._loud(false))


func _bang(who: Node, to: Vector3) -> void:
	var by: Node = who if is_instance_valid(who) else null
	var w: Dictionary = m._horde.ways[_k]
	var along: Vector3 = (m._horde._on(w, float(w["len"]) - 20.0)[1] as Vector3)
	game.shots.explode(to + Vector3(0, 0.6, 0), 900.0, 10.4, by, 1, true)
	_after(0.28, func() -> void: game.shots.explode(to - along * 8.0 + Vector3(0, 0.6, 0), 500.0, 9.0, by, 1, true))
	_after(0.55, func() -> void: game.shots.explode(to + along * 6.0 + Vector3(0, 0.6, 0), 300.0, 7.0, by, 1))
	m._line = minf(14.0, m._line + 5.0)
	var f := _friend("matilda")
	if not f.is_empty():
		f["st"]["kick"] = false
	_after(0.5, func() -> void: game.hud.banner("DIRECT HIT!", "", true))
	_say("heavy", "DIRECT HIT! Did that kangaroo just...?", "b3", true)


# ================================================================= 2: Flash
func _to_flash() -> void:
	stage = FLASH
	t = 0.0
	_came = false
	if _friend("flash").is_empty():
		m.all_do("_flash_stands")
	var f := _friend("flash")
	if f.is_empty():
		return
	game.bank._sets.merge((load("res://scripts/line/sloth_sounds.gd") as GDScript).all(), true)
	m.all_do("_rally_crate", [_sloth], false)
	_stand(f, _sloth)
	m.title = "GET TO FLASH!"
	m.hint = "Run to him and press F. He wants your gun."
	m.aim_name = "FLASH: press F"
	m.aim = _sloth + Vector3(0, 1.3, 0)
	game.hud.banner("GET TO FLASH!!!", "Run to him and press F: he takes your gun.", true)
	_say("sniper", "Flash is up here! Get to Flash! Give him your gun!", "f1", true, _sloth)
	_say("heavy", "Give the SLOTH your gun?!", "f2")
	var f2 := _friend("matilda")           # she's done enough
	if not f2.is_empty():
		f2["way"] = PackedVector3Array([game.level.near(m._spot("pad") + Vector3(3.0, 0, 5.0))])
		f2["i"] = 0


## Something for a small sloth to stand on, on every computer.
func put_crate(p: Vector3) -> void:
	var b := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = Vector3(0.95, CRATE, 0.70)
	b.mesh = x
	var w := StandardMaterial3D.new()
	w.albedo_color = Color(0.20, 0.24, 0.13)
	w.roughness = 0.9
	b.material_override = w
	add_child(b)
	b.global_position = p - Vector3(0, CRATE * 0.5, 0)
	for z: float in [-0.22, 0.22]:
		var s := MeshInstance3D.new()
		var y := BoxMesh.new()
		y.size = Vector3(0.97, CRATE * 0.16, 0.06)
		s.mesh = y
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.72, 0.58, 0.14)
		s.material_override = g
		b.add_child(s)
		s.position = Vector3(0, CRATE * 0.10, z * 1.55)


func _stand(f: Dictionary, p: Vector3) -> void:
	var n: Node3D = f["node"]
	f["way"] = PackedVector3Array()
	m.all_do("_rally_puff", [n.global_position], false)
	n.global_position = p
	m.all_do("_rally_puff", [p], false)
	game.sound("sloth/up", p, 4.0)


func near_flash(u: Node) -> bool:
	var f := _friend("flash")
	return not f.is_empty() and u != null and (f["node"] as Node3D).global_position.distance_to(u.global_position) < 3.6


func pressed_f(who: Node) -> bool:
	if stage != FLASH:
		return stage > OFF and stage < WAKE          # the gorillas have something better to do just now
	if near_flash(who):
		_take(who)
	else:
		game.note_for(int(who.uid), "Closer! Run to Flash, then press F.")
	return true


func _take(who: Node) -> void:
	var f := _friend("flash")
	stage = THROW
	t = 0.0
	_gun_id = str(who.guns[0]["g"]["third"]) if "guns" in who and not who.guns.is_empty() else "rifle"
	m.all_do("_rally_gun", [_gun_id])
	m.all_do("_rally_lend", [int(who.uid)], false)
	m.all_do("_rally_quiet", [], false)
	m.counter = ""
	if not f.is_empty():
		_stand(f, _sloth)
		var n: Node3D = f["node"]
		f["st"] = {"speed": 0.0, "gun": true}
		var to := _crowd(NEIGHBOUR[_k], 10.0)
		var d := ((to - _sloth) * Vector3(1, 0, 1)).normalized()
		n.rotation.y = atan2(-d.x, -d.z)
		for u in game.foes():                  # whoever stands right beside him is the first
			if is_instance_valid(u) and u.brain and u.global_position.distance_to(_sloth) < 9.0:
				u._die((u.global_position - _sloth).normalized() * 3.0 + Vector3(0, 1.5, 0), "bullet", false)
		_film_flash(2.1, 2.2)
	_say("medic", "Is that sloth... SHOOTING?", "t1", true)
	_to_throw(who)


## Him from in front, and then over his shoulder what he does to them.
func _film_flash(front: float, back: float) -> void:
	var to := _crowd(NEIGHBOUR[_k], 10.0)
	var d := ((to - _sloth) * Vector3(1, 0, 1)).normalized()
	var side := d.cross(Vector3.UP)
	var cuts := [[front, _sloth + d * 1.75 + side * 0.85 + Vector3(0, 0.78, 0), _sloth + Vector3(0, -0.90, 0), 50.0]]
	if back > 0.0:
		cuts.append([back, _sloth - d * 2.0 - side * 0.75 + Vector3(0, 1.45, 0), to + Vector3(0, -1.4, 0), 54.0])
	m._all_film(cuts)


## What the card at the right says while the animals run this.
func card(d: Dictionary) -> Dictionary:
	var who := {BOMB: ["matilda", "kangaroo", "Matilda", "B: she kicks it!", 2.0], FLASH: ["flash", "flash", "Flash", "wants your gun!", 1.35], THROW: ["flash", "flash", "Flash", "has your gun. Look at him!", 1.35], OVER: ["flash", "flash", "Flash", "has your gun", 1.35],
		WAKE: ["bruno", "saint_bernard", "Bruno", "gets your team up", 1.5]}.get(stage, []) as Array
	var f := _friend(who[0]) if not who.is_empty() else {}
	if f.is_empty():
		d.merge({"f": false, "ready": false, "busy": true, "now": "are on their way", "wait": 0.0, "did": ""}, true)
		return d
	d.merge({"kind": who[1], "name": who[2], "node": f["node"], "high": who[4], "card": true, "tag": true, "f": stage == FLASH, "ready": stage == FLASH, "busy": stage != FLASH, "now": who[3], "tell": "", "wait": 0.0, "of": 0.0,
		"did": "stopped by Flash: %d" % flash_got if stage in [THROW, OVER] else "", "meet": false, "word": "give Flash your gun"}, true)
	return d


# ================================================================= 3: grenades, grenades, grenades
func _to_throw(_who: Node) -> void:
	stage = THROW
	t = 0.0
	thrown = 0
	_shown = false
	quokkas.on = true
	quokkas._next = 0.2
	m.title = "THROW GRENADES!"
	m.hint = "The quokkas keep bringing you more. Key 1 is your pistol."
	m.aim = Vector3.INF
	m.aim_name = ""
	_after(4.4, func() -> void: game.hud.banner("GRENADES!", "The quokkas bring them, you throw them: G. Your pistol is on key 1.", true))
	_say_later(4.3, "engineer", "Quokkas! With grenades! Throw them all!", "t2")


func need() -> int:
	return ENOUGH * maxi(1, game.people().size())


## A grenade of yours has gone off.
func boomed(who: Node) -> void:
	if stage == THROW and is_instance_valid(who) and who.is_player:
		thrown += 1


func _throwing(_dt: float, _who: Node) -> void:
	m.tasks = [["Throw the quokkas' grenades", thrown >= need(), "G: %d of %d" % [mini(thrown, need()), need()]], ["Shoot with your pistol", false, "key 1. Flash has stopped %d" % flash_got]]
	m.counter = "%d stopped. They keep coming!" % m._horde.stopped
	if t > 6.0 and not _shown:                 # a look at who else is working
		_shown = true
		_film_apes()
	if t > 14.0 and thrown >= need() or t > LONGEST:
		stage = OVER
		quokkas.on = false
		m.tasks = []
		m.counter = ""
		_say("sniper", "Flash is still shooting. He hasn't blinked. He CAN'T blink that fast.", "t5")


## (The owner: "the gorillas need to be going crazy, beating their chests while some throw grenades, and worth a short cut scene to them doing both".)
func _film_apes() -> void:
	var p: Vector3 = m.troop.apes[0]["pos"]
	var q: Vector3 = m.troop.apes[2]["pos"]
	var ready_: bool = [0, 2].all(func(i): return m.troop.apes[i]["job"] == "stay")
	if not ready_:
		_film_flash(2.4, 0.0)
		return
	var mid := p.lerp(q, 0.5)
	var into: Vector3 = _top(_k)[1]
	var side := into.cross(Vector3.UP)
	# from below, from where the others see them: both drum on their chests
	_ape_does(0, "beat", 2.5)
	_ape_does(2, "beat", 2.4)
	# then over their shoulders: one throws, the other drums, and the other way round
	_after(2.45, func() -> void: _ape_does(0, "throw", 0.9))
	_after(3.45, func() -> void:
		_ape_does(2, "throw", 0.9)
		_ape_does(0, "beat", 1.8))
	m._all_film([[2.4, mid - into * 3.7 + side * 0.5 + Vector3(0, 0.75, 0), mid + Vector3(0, -0.15, 0), 54.0],
		[2.7, mid + into * 4.4 + side * 1.2 + Vector3(0, 2.1, 0), mid - into * 4.0 + Vector3(0, -0.5, 0), 62.0],
		[1.7, _sloth + _front() * 1.8 - _front().cross(Vector3.UP) * 0.8 + Vector3(0, 0.75, 0), _sloth + Vector3(0, -0.90, 0), 46.0]])
	_say("heavy", "And who gave the GORILLAS grenades?!", "t3", true)
	_say_later(3.4, "medic", "The quokkas did.", "t4")


func _front() -> Vector3:
	return ((_crowd(NEIGHBOUR[_k], 10.0) - _sloth) * Vector3(1, 0, 1)).normalized()


# ---- the gorillas: Tumbo and Knuckles beside you, the other three each at a road of their own; a quokka with the first four. They throw, they drum on
# their chests, they hammer on the ground: one after the other, and never all the same
const APES := [0, 2, 1, 3, 4]
var _road := {}                      # ape -> road
var _does := {}                      # ape -> {what, t, n}

func _apes_go() -> void:
	m.troop.call_back()
	m.troop.rest_t = 0.0
	var free: Array = range(m._horde.ways.size()).filter(func(k): return k != _k and k != NEIGHBOUR[_k % NEIGHBOUR.size()])
	for j in APES.size():
		var i: int = APES[j]
		var a: Dictionary = m.troop.apes[i]
		_road[i] = _k if j < 2 else free[(j - 2) % free.size()]
		var at: Array = _top(_road[i])
		var into: Vector3 = at[1]
		var side := into.cross(Vector3.UP)
		a["job"] = "go"
		a["goal"] = game.level.near((at[0] as Vector3) + into * [3.0, 3.4, 4.0, 4.0, 4.0][j] - side * [2.5, 5.0, 1.5, 1.5, 1.5][j])
		a["path_t"] = -9.0
		_does[i] = {"what": "beat", "t": 0.5 + 0.35 * j, "n": j}
	for j in helpers.size():
		var h: Dictionary = helpers[j]
		h["ape"] = APES[j]
		var into: Vector3 = _top(_road[APES[j]])[1]
		h["at"] = m.troop.apes[APES[j]]["goal"] + into * 1.7 + into.cross(Vector3.UP) * (0.8 if j != 1 else -0.8)
		var n: Node3D = h["node"]
		n.visible = true
		n.global_position = game.level.near(h["at"] + into * randf_range(9.0, 12.0))


func _ape_does(i: int, what: String, secs: float) -> void:
	var a: Dictionary = m.troop.apes[i]
	if a["job"] != "stay" or stage >= WAKE:
		return
	var st: Dictionary = a["st"]
	var d: Dictionary = _does[i]
	d["what"] = what
	d["t"] = secs
	d["n"] = int(d["n"]) + 1
	st["beat"] = what == "beat"
	st["up"] = 1.0 if what == "beat" else 0.0
	st["hoot"] = what == "beat" and int(d["n"]) % 2 == 0
	st["sit"] = false
	var loud := 6.0 if i == 0 else 1.0
	var high: float = [0.9, 1.1, 1.0, 1.35, 1.3][i]
	match what:
		"beat":
			game.sound("ape/drum", a["pos"], loud, high)
			if randf() < 0.6:
				game.sound("ape/hoot", a["pos"], loud - 2.0, high)
		"slam":
			st["slam"] = int(st["slam"]) + 1
			_after(0.35, func() -> void:
				game.sound("ape/slam", a["pos"], loud - 2.0, high)
				game.shake(a["pos"], 3.0))
		"throw":
			_ape_throws(i)


func _apes(dt: float) -> void:
	if stage < BOMB or stage > OVER:
		return
	for i in APES:
		var a: Dictionary = m.troop.apes[i]
		if a["job"] != "stay":
			continue
		var d: Dictionary = _does[i]
		var out: Vector3 = -(_top(_road[i])[1] as Vector3)
		a["yaw"] = atan2(-out.x, -out.z)
		d["t"] = float(d["t"]) - dt
		if float(d["t"]) > 0.0:
			continue
		match int(d["n"]) % 5:
			0, 3:
				_ape_does(i, "beat", randf_range(1.5, 2.3))
			2:
				_ape_does(i, "slam", 0.75)
			_:
				_ape_does(i, "throw", randf_range(0.95, 1.3))


func _ape_throws(i: int) -> void:
	var a: Dictionary = m.troop.apes[i]
	a["st"]["throw"] = int(a["st"]["throw"]) + 1
	for h in helpers:
		if h["ape"] == i:
			h["st"]["carry"] = false
			h["st"]["offer"] = 0.0
			h["again"] = 0.9
	var to := _crowd(_road[i], randf_range(4.0, 18.0)) + Vector3(randf_range(-1.5, 1.5), 0.3, randf_range(-1.5, 1.5))
	var from: Vector3 = (a["pos"] as Vector3) + Vector3(0, 2.3, 0)
	var secs := clampf(from.distance_to(to) / 15.0, 0.9, 1.9)
	m.all_do("_rally_takes", [i], false)
	_after(0.62, func() -> void:
		m.all_do("_rally_throws", [from, to, secs], false)
		_after(secs, func() -> void:
			if stage < WAKE:
				game.shots.explode(to, 190.0, 6.0, null, 1)))


## On every computer: the grenade is in his hands until he lets go.
func in_his_hands(i: int) -> void:
	if i < 0 or i >= m.troop.apes.size():
		return
	var hold := (m.troop.apes[i]["node"] as Node3D).find_child("Carry", true, false) as Node3D
	if hold == null:
		return
	var n: Node3D = quokkas._grenade()
	n.scale = Vector3.ONE * 2.2
	n.visible = false
	hold.add_child(n)
	var tw := n.create_tween()
	tw.tween_interval(0.22)
	tw.tween_callback(n.show)
	tw.tween_interval(0.40)
	tw.tween_callback(n.queue_free)


func _helpers(dt: float) -> void:
	for h in helpers:
		var n: Node3D = h["node"]
		if not n.visible:
			continue
		var st: Dictionary = h["st"]
		var to: Vector3 = (h["at"] as Vector3) - n.global_position
		to.y = 0.0
		if to.length() > 0.35:
			st["speed"] = 4.4
			st["sit"] = false
			n.global_position += to.normalized() * minf(4.4 * dt, to.length())
			n.global_position.y = lerpf(n.global_position.y, (h["at"] as Vector3).y, minf(1.0, dt * 6.0))
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), minf(1.0, dt * 9.0))
		else:
			st["speed"] = 0.0
			var ape: Vector3 = m.troop.apes[h["ape"]]["pos"] - n.global_position
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-ape.x, -ape.z), minf(1.0, dt * 9.0))
			h["again"] = float(h.get("again", 0.0)) - dt
			if float(h["again"]) <= 0.0:       # the next one, please
				st["carry"] = true
				st["offer"] = move_toward(float(st.get("offer", 0.0)), 1.0, dt * 3.5)
				st["happy"] = 0.0
			else:
				st["happy"] = clampf(sin(float(h["again"]) / 0.9 * PI), 0.0, 1.0)
		(h["grenade"] as Node3D).visible = bool(st.get("carry", false))
		if game.near_camera(n.global_position, 70.0):
			Animals.animate(n, st, dt)


func _face(f: Dictionary, at: Vector3, dt: float) -> void:
	if f.is_empty() or int(f["i"]) < f["way"].size():
		return
	var n: Node3D = f["node"]
	var d := at - n.global_position
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 7.0))


# ================================================================= Flash shoots, on every computer (who falls, the host says)
func take_gun(id: String) -> void:
	var f := _friend("flash")
	if f.is_empty():
		return
	give_back()
	_gun_id = id
	_gun = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Men.gun_mesh(id)
	mi.ignore_occlusion_culling = true
	mi.extra_cull_margin = 1.0
	mi.material_override = Men.Mats.of(str(game.level_info.get("cloth", "desert")), 1)
	_gun.add_child(mi)
	(f["node"] as Node3D).add_child(_gun)
	_gun.position = GRIP
	_muzzle = Marker3D.new()
	_gun.add_child(_muzzle)
	_muzzle.position = MenGuns.info(id)["muzzle"]
	f["st"]["gun"] = true


func give_back() -> void:
	if is_instance_valid(_gun):
		_gun.queue_free()
	_gun = null
	var f := _friend("flash")
	if not f.is_empty():
		f["st"].erase("gun")


func _shoot(dt: float) -> void:                # the host: two or three a second, as long as he has it
	if not is_instance_valid(_gun) or stage > OVER or not is_instance_valid(m._horde):
		return
	_kill_t -= dt
	if _kill_t > 0.0:
		return
	_kill_t = randf_range(0.25, 0.5)
	if _aim_at != Vector3.INF:                 # he turns with it
		var n := _gun.get_parent() as Node3D
		var d := _aim_at - n.global_position
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 0.35)
	var eye := _gun.global_position + Vector3(0, 0.25, 0)
	var at := _someone(eye)
	if at == Vector3.INF:
		return
	var hit: Dictionary = m._horde.hit(eye, (at - eye).normalized(), 90.0, 0.3)
	if hit.has("id"):
		m.all_do("_army_down", [[hit["id"]], eye])
		flash_got += 1


## Somebody on his own road: he doesn't turn his back on it. (Worked out from where he stands, so that a friend's computer finds the same road.)
func _someone(eye: Vector3) -> Vector3:
	var best := 0
	for k in m._horde.ways.size():
		if (_top(k)[0] as Vector3).distance_squared_to(eye) < (_top(best)[0] as Vector3).distance_squared_to(eye):
			best = k
	var out := -(_top(best)[1] as Vector3)
	for i in 8:
		var p: Vector3 = m._horde.someone_for(eye, 62.0)
		if p != Vector3.INF and ((p - eye) * Vector3(1, 0, 1)).normalized().dot(out) > 0.72:
			return p
	return Vector3.INF


func _process(dt: float) -> void:
	if game == null:
		return
	_fly(dt)
	if _told != stage:                         # (for the tests: what this computer sees)
		_told = stage
		print("LINE rally %d: %d down, Flash %s, %s" % [stage, game.squad().filter(func(u): return u.downed).size(), "has the %s" % _gun_id if is_instance_valid(_gun) else "has no gun", "mine is lent" if game.lent else "I have mine"])
	if not is_instance_valid(_gun) or not is_instance_valid(m._horde) or not _gun.is_inside_tree():
		return
	var shake := 0.0
	if stage in [THROW, OVER]:
		_shot_t -= dt
		if _shot_t <= 0.0:
			_burst -= 1
			if _burst <= 0:
				_burst = randi_range(5, 9)
				_shot_t = 0.42
				_aim_at = _someone(_gun.global_position + Vector3(0, 0.3, 0))
			else:
				_shot_t = 0.095
				if _aim_at != Vector3.INF:
					var a := _muzzle.global_position
					var d := (_aim_at + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.6), randf_range(-1, 1)) * 0.6 - a).normalized()
					game.shots._tracer(a, a + d * (a.distance_to(_aim_at) + 6.0), 1)
					if game.fx:
						game.fx.muzzle_flash(_muzzle, 0.9)
					game.bank.gun({"lmg": "mg", "smg": "smg", "sniper": "sniper"}.get(_gun_id, "rifle"), a)
		shake = clampf(_shot_t / 0.095, 0.0, 1.0) if _burst > 0 else 0.0
	var aim := 0.0
	if _aim_at != Vector3.INF:                 # the barrel follows whoever it is, as far as his arms go
		var l: Vector3 = (_gun.get_parent() as Node3D).to_local(_aim_at) - GRIP
		aim = clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.30, 0.25)
		_gun.rotation.y = lerp_angle(_gun.rotation.y, clampf(atan2(-l.x, -l.z), -0.16, 0.16), minf(1.0, dt * 8.0))
	_gun.rotation.x = lerp_angle(_gun.rotation.x, aim, minf(1.0, dt * 8.0))
	_gun.position = GRIP + Vector3(0, 0.004 * shake, 0.030 * shake)


# ================================================================= things in the air, on every computer
func put_pack(p: Vector3) -> void:
	if is_instance_valid(_pack):
		_pack.queue_free()
	_pack = Node3D.new()
	add_child(_pack)
	var olive := StandardMaterial3D.new()
	olive.albedo_color = Color(0.27, 0.28, 0.15)
	olive.roughness = 0.9
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.10, 0.10, 0.09)
	for q in [[Vector3(0.52, 0.30, 0.34), Vector3.ZERO, olive], [Vector3(0.06, 0.32, 0.36), Vector3(-0.15, 0, 0), dark], [Vector3(0.06, 0.32, 0.36), Vector3(0.15, 0, 0), dark], [Vector3(0.16, 0.05, 0.12), Vector3(0, 0.17, 0), dark]]:
		var b := MeshInstance3D.new()
		var x := BoxMesh.new()
		x.size = q[0]
		b.mesh = x
		b.material_override = q[2]
		b.position = q[1]
		_pack.add_child(b)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.14, 0.08)
	l.omni_range = 2.6
	l.light_energy = 2.2
	l.position = Vector3(0, 0.34, 0)
	_pack.add_child(l)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	lamp.mesh = s
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0.1, 0.05)
	red.emission_enabled = true
	red.emission = Color(1, 0.12, 0.06)
	red.emission_energy_multiplier = 3.0
	lamp.material_override = red
	lamp.position = Vector3(0, 0.21, 0)
	_pack.add_child(lamp)
	_pack.global_position = p + Vector3(0, 0.16, 0)
	_pack_t = -1.0


func kick_pack(from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(_pack):
		put_pack(from)
	_pack_from = from + Vector3(0, 0.3, 0)
	_pack_to = to + Vector3(0, 0.4, 0)
	_pack_t = -KICKS


func throw_one(from: Vector3, to: Vector3, secs: float) -> void:
	var n: Node3D = quokkas._grenade()
	n.scale = Vector3.ONE * 2.2
	add_child(n)
	n.global_position = from
	_in_air.append({"node": n, "from": from, "to": to, "t": 0.0, "long": secs})


func _fly(dt: float) -> void:
	if is_instance_valid(_pack) and _pack_t > -5.0 and _pack_t != -1.0:
		var was := _pack_t
		_pack_t += dt
		if was < 0.0 and _pack_t >= 0.0:
			game.bank.play("sloth/slap" if game.bank.has("sloth/slap") else "hit/metal", _pack_from, 8.0, 0.8)
		if _pack_t >= 0.0:
			var k := clampf(_pack_t / FLIES, 0.0, 1.0)
			_pack.global_position = _pack_from.lerp(_pack_to, k) + Vector3(0, 6.5 * 4.0 * k * (1.0 - k), 0)
			_pack.rotation = Vector3(-9.0 * k, 3.0 * k, 4.0 * k)
			if k >= 1.0:
				_pack.queue_free()
				_pack = null
	for q in _in_air.duplicate():
		q["t"] = float(q["t"]) + dt
		var k := clampf(float(q["t"]) / float(q["long"]), 0.0, 1.0)
		var n: Node3D = q["node"]
		var up: float = 4.5 * float(q["long"])
		n.global_position = (q["from"] as Vector3).lerp(q["to"], k) + Vector3(0, up * k * (1.0 - k) * 2.0, 0)
		n.rotation += Vector3(9.0, 5.0, 0.0) * dt
		if k >= 1.0:
			n.queue_free()
			_in_air.erase(q)


# ================================================================= after the jets: that dog
func wake() -> void:
	stage = WAKE
	t = 0.0
	_help = 0.0
	quokkas.on = false
	m.all_do("_rally_back", [])
	for a in m.troop.apes:
		if a["job"] in ["stay", "go"]:
			a["job"] = "follow"
			a["st"].merge({"beat": false, "up": 0.0, "hoot": false}, true)
	_down = _down.filter(func(u): return is_instance_valid(u) and u.alive and u.downed)
	_down.sort_custom(func(a, b): return a.kit_id == "medic" and b.kit_id != "medic")
	var f := _friend("bruno")
	if f.is_empty() or _down.is_empty():
		_all_up()
		return
	var u: Node = _down[0]
	var n: Node3D = f["node"]
	var d: Vector3 = ((m._spot("pad") - u.global_position) * Vector3(1, 0, 1)).normalized()
	n.global_position = game.level.near(u.global_position + d * 9.0)
	f["fast"] = 8.0
	f["way"] = PackedVector3Array()
	f["i"] = 0
	var side := d.cross(Vector3.UP)
	m._all_film([[3.9, u.global_position + d * 1.2 + side * 3.6 + Vector3(0, 1.5, 0), u.global_position + d * 0.8 + Vector3(0, -0.9, 0), 52.0]])
	_say("medic", "Something is licking my face.", "w1")
	_after(3.4, func() -> void: _say("heavy", "Good dog. GOOD dog.", "w2"))
	game.hud.banner("The line held.", "Bruno gets your team back up.", true)


func _bruno(dt: float) -> void:
	t += dt
	_down = _down.filter(func(u): return is_instance_valid(u) and u.alive and u.downed)
	var f := _friend("bruno")
	if _down.is_empty() or f.is_empty() or t > 40.0:
		_all_up()
		return
	var u: Node = _down[0]
	u.bleed = 9999.0
	var n: Node3D = f["node"]
	var far := n.global_position.distance_to(u.global_position)
	if far < 2.1:
		f["way"] = PackedVector3Array()
		_face(f, u.global_position, dt)
		f["st"]["nose"] = true
		_help += dt
		if _help > 1.1:
			_help = 0.0
			u.get_up(0.8)
			m.all_do("_helper_says", ["Bruno got %s back up" % u.call_sign], false)
		return
	_help = 0.0
	_way_t -= dt
	if _way_t <= 0.0 or int(f["i"]) >= f["way"].size():
		_way_t = 0.7
		var way: PackedVector3Array = game.level.path(n.global_position, u.global_position)
		f["way"] = way if way.size() > 1 else PackedVector3Array([u.global_position])
		f["i"] = mini(1, f["way"].size() - 1)


func _all_up() -> void:
	for u in _down:
		if is_instance_valid(u) and u.downed:
			u.get_up(0.8)
	_down = []
	stage = DONE


## The helicopter leaves: everybody up, and nobody of ours stands about in the goodbye.
func clear() -> void:
	if stage == OFF:
		return
	_all_up()
	visible = false
	for h in helpers:
		h["node"].visible = false


# ================================================================= the test player
func auto_goal() -> Vector3:
	match stage:
		HIT, BOMB:
			return _cover
		FLASH:
			var f := _friend("flash")
			return game.level.near((f["node"] as Node3D).global_position + Vector3(1.2, 0, 0)) if not f.is_empty() else _cover
		THROW, OVER:
			return game.level.near((_top(_k)[0] as Vector3) + (_top(_k)[1] as Vector3) * 5.5)
	return Vector3.INF


func auto_press() -> void:
	match stage:
		BOMB:
			if t > 1.5:
				m.blow_gate()
		FLASH:
			if near_flash(game.me):
				m.on_animal_key()
		THROW:
			if game.me.grenades > 0 and game.me.active():
				game.shots.lob(game.me, _crowd(_k, randf_range(3.0, 12.0)))
