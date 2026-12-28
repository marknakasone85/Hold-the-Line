extends "res://scripts/line/farewell.gd"
## One of the six is caught (the owner, 2026-12-29: "you hold E to capture the X, but then nothing is shown... it should be the character there
## hiding, then a scene of the team detaining them as they are dragged out"). Thirteen seconds, everybody sees it, Space skips it:
## 0 where he hid, 1 hands up, 2 on the ground while somebody ties him up, 3 two of you drag him out. Nobody can hurt you meanwhile
## (mission_base.arrest). Everybody here is a stand-in, as in the goodbyes.
##   show(game, who, how, hide, yaw, stage, out, kit)   -> signal finished          camera(dt) -> true while it runs
## how: hide_under, hide_deep, duck, stand_in, blanket (villain.gd); "" = he was just standing there: no first picture.

const Villain := preload("res://scripts/line/villain.gd")
const LONG := [2.6, 3.0, 3.8, 3.9]
const LENGTH := 13.3
## Two of these take him out: whoever pressed E, and the first of the others here.
const HELP := ["heavy", "rifleman", "medic"]

## [who says it, what] for each picture. "me": whoever pressed E; "he": the one you've caught.
const WORDS := {
	"regent": [["me", "Found him. Under his own desk."], ["he", "Do you have ANY idea who I am?"], ["mate", "No. Hands behind your back, Your Highness."], ["he", "Careful! This coat is WHITE!"]],
	"marshal": [["me", "He's in the cupboard. With the coats."], ["he", "I surrender! To you! Not to the gorilla!"], ["mate", "Hold still. This goes round your wrists."], ["he", "My hat! He still has my HAT!"]],
	"falconer": [["me", "That parcel is wearing boots."], ["he", "...I'm a parcel."], ["mate", "Then let's tie you up like one."], ["he", "Put me down! I'm FRAGILE!"]],
	"colonel": [["me", "There's a straw hat behind that desk. It's shaking."], ["he", "I give up. Is the llama here?"], ["mate", "She's waiting outside. She has something for you."], ["he", "No! NO! Not the llama!"]],
	"admiral": [["me", "Under his own desk. With a cushion."], ["he", "A captain never leaves his ship!"], ["mate", "It's a train."], ["he", "I want to speak to the driver!"]],
	"scorn": [[], ["he", "You took five kings. Kings are cheap. I have an ARMY."], ["mate", "Five kings, one bald man. Good day at work."], ["he", "Put me DOWN! This is MY island!"]],
}

var who := ""
var how := ""
var him: Node3D
var _hide := Vector3.ZERO
var _hide_yaw := 0.0
var _out := Vector3(0, 0, -1)
var _side := Vector3.RIGHT
var _me_kit := "rifleman"
var _mate_kit := "heavy"
var _me: Dictionary = {}
var _mate: Dictionary = {}
var _seat := Vector3.ZERO           # where the camera stands in this picture
var _far := 4.0                     # how far they can drag him
var _said_it := {}


func show_it(g: Node, id: String, how_: String, hide: Vector3, yaw: float, stage: Vector3, out: Vector3, kit: String) -> void:
	game = g
	who = id
	how = how_
	_w = {"size": 0.6}
	_hide = hide
	_hide_yaw = yaw
	_at = stage
	_out = Vector3(out.x, 0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.1 else Vector3(0, 0, -1)
	_front = _out
	_side = _out.cross(Vector3.UP)
	_me_kit = kit if kit in KITS else "rifleman"
	for k: String in HELP:
		if k != _me_kit:
			_mate_kit = k
			break
	_far = _free(_at + Vector3(0, 0.45, 0), _out, 9.0)
	_hide_everybody()
	him = Villain.new()
	add_child(him)
	him.setup(who)
	var cloth := str(game.level_info.get("cloth", "desert"))
	_me = _man(_me_kit, cloth)
	_mate = _man(_mate_kit, cloth)
	for n in [him, _me["node"], _mate["node"]]:
		_layers(n)
	_fill = OmniLight3D.new()
	_fill.light_color = Color(1.0, 0.94, 0.86)
	_fill.omni_range = 8.0
	_fill.omni_attenuation = 0.8
	_fill.light_energy = 1.3
	_fill.light_specular = 0.2
	add_child(_fill)
	_screen()
	_was_fov = g.cam.fov
	_on = true
	_cut = 0 if how == "" else -1
	print("LINE a scene: %s is caught" % who)
	_next()


func _man(kit: String, cloth: String) -> Dictionary:
	var n: Node3D = Soldiers.build(str(G.KIT[kit]["body"]), 1, "medic:" + cloth if kit == "medic" else cloth, 0)
	add_child(n)
	return {"node": n, "kit": kit, "st": {"speed": 0.0, "aim": 0.0}}


## Your own people, whoever you've caught, and every enemy near enough to walk through the picture.
func _hide_everybody() -> void:
	for u in game.fighters:
		if u is Node3D and is_instance_valid(u) and u.visible and not (u.kit_id in ["e_car", "e_truck"]) and (u.team == 1 or u.global_position.distance_to(_at) < 16.0):
			u.visible = false
			_hid.append(u)
	if game.view:
		game.view.visible = false


# ---------------------------------------------------------------- room
func _free(from: Vector3, d: Vector3, far: float) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * far, 1))
	return far if h.is_empty() else from.distance_to(h["position"])


## A place for the camera: `far` from `to`, `high` over the floor, as near to the direction `d` as there's room for it, and with nothing in the
## picture's way: it must see `wide` to the left and to the right of him, and the floor he's on.
func _stand_at(to: Vector3, floor_y: float, d: Vector3, far: float, high: float, wide := 0.0) -> Vector3:
	var best := to + d * 1.0
	var bl := -99.0
	for a: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.35, -1.35, 1.8, -1.8, 2.4, -2.4, PI]:
		var p := to + d.rotated(Vector3.UP, a) * far
		p.y = floor_y + high
		var all := to.distance_to(p)
		var l := _free(to, (p - to).normalized(), all + 0.25) - 0.25
		var q := to + (p - to).normalized() * minf(l, all)
		var score := l - absf(a) * 0.10
		if wide > 0.0:
			var side := (q - to).cross(Vector3.UP).normalized()
			for see: Vector3 in [to + side * wide, to - side * wide, Vector3(to.x, floor_y + 0.15, to.z), to + side * wide * 0.6 + Vector3(0, floor_y + 0.2 - to.y, 0), to - side * wide * 0.6 + Vector3(0, floor_y + 0.2 - to.y, 0)]:
				if _free(q, (see - q).normalized(), q.distance_to(see)) < q.distance_to(see) - 0.05:
					score -= 0.7
		if score > bl:
			bl = score
			best = q
	return best


## A free piece of floor near `h` where three people and a camera have room, and the way out from there: [place, direction].
static func stage(g: Node, h: Vector3) -> Array:
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var ray := func(a: Vector3, b: Vector3) -> float:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 256))
		return a.distance_to(b) if r.is_empty() else a.distance_to(r["position"])
	var best: Vector3 = g.mission._by(h)
	var bk := -1e9
	for r: float in [0.0, 1.2, 1.7, 2.3, 3.0, 3.8, 4.7, 5.6]:
		for k in (1 if r == 0.0 else 12):
			var a := TAU * k / 12.0 + r
			var q := h + Vector3(cos(a), 0, sin(a)) * r
			var n: Vector3 = g.mission._by(q)
			if Vector2(n.x - q.x, n.z - q.z).length() > 0.3 or absf(n.y - h.y) > 0.6:
				continue
			var up := Vector3(0, 1.25, 0)
			if r > 0.0 and float(ray.call(h + up, n + up)) < h.distance_to(n) - 0.1:
				continue
			var least := 9.0
			var sum := 0.0
			for j in 8:
				var d := Vector3(cos(TAU * j / 8.0), 0, sin(TAU * j / 8.0))
				var l: float = minf(ray.call(n + Vector3(0, 0.4, 0), n + Vector3(0, 0.4, 0) + d * 3.0), ray.call(n + up, n + up + d * 3.0))
				least = minf(least, l)
				sum += l
			var score := minf(least, 1.6) * 2.0 + sum / 8.0 - r * 0.30
			if score > bk:
				bk = score
				best = n
	var out := Vector3(0, 0, -1)
	var ol := -1.0
	for j in 16:
		var d := Vector3(cos(TAU * j / 16.0), 0, sin(TAU * j / 16.0))
		var s := d.cross(Vector3.UP) * 0.72
		var l := 8.0
		for o: Vector3 in [Vector3.ZERO, s, -s]:
			l = minf(l, ray.call(best + o * 0.5 + Vector3(0, 0.4, 0), best + o + d * 8.0 + Vector3(0, 0.4, 0)))
		var far := best + d * minf(l, 4.0)
		if absf(float(g.mission._by(far).y) - best.y) > 0.4:          # not down a staircase
			l *= 0.4
		if l > ol + 0.3:
			ol = l
			out = d
	return [best, out]


## A corner for somebody who doesn't want to be seen, a few steps from `p`: beside a wall, but with room to walk up to him: [place, which way he looks].
static func nook(g: Node, p: Vector3) -> Array:
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var best: Vector3 = g.mission._by(p)
	var look := Vector3(0, 0, -1)
	var bk := -1e9
	for r: float in [3.4, 4.2, 5.0, 6.0]:
		for k in 16:
			var a := TAU * k / 16.0 + r
			var q := p + Vector3(cos(a), 0, sin(a)) * r
			var n: Vector3 = g.mission._by(q)
			if Vector2(n.x - q.x, n.z - q.z).length() > 0.25 or absf(n.y - p.y) > 0.4 or not g.clear_line(p + Vector3(0, 1.4, 0), n + Vector3(0, 1.0, 0)):
				continue
			var l: Array = []
			for j in 12:
				var d := Vector3(cos(TAU * j / 12.0), 0, sin(TAU * j / 12.0))
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(n + Vector3(0, 0.35, 0), n + Vector3(0, 0.35, 0) + d * 4.0, 1 | 256))
				l.append(4.0 if h.is_empty() else (n + Vector3(0, 0.35, 0)).distance_to(h["position"]))
			var least: float = l.min()
			if least < 0.42:
				continue
			var away: int = l.find(least)
			var ahead: float = l[(away + 6) % 12]
			var score := -absf(least - 0.62) * 2.0 + minf(ahead, 3.5) - absf(r - 4.0) * 0.2
			if score > bk:
				bk = score
				best = n
				look = Vector3(cos(TAU * (away + 6) / 12.0), 0, sin(TAU * (away + 6) / 12.0))
	return [best, look]


# ---------------------------------------------------------------- the pictures
func _next() -> void:
	_cut += 1
	_t = 0.0
	if _cut >= LONG.size():
		_end()
		return
	var a: Node3D = _me["node"]
	var b: Node3D = _mate["node"]
	a.visible = _cut > 0
	b.visible = _cut > 0
	match _cut:
		0:                                     # where he hid
			him.global_position = _hide
			him.rotation.y = _hide_yaw
			him.hide_in(how)
			him.settle()
			var look := -him.global_basis.z
			match how:
				"stand_in":
					_seat = _stand_at(_hide + Vector3(0, 1.35, 0), _hide.y, look, 2.6, 1.5)
				"hide_under":                  # his boots, from the other side of the desk
					_seat = _stand_at(_hide + Vector3(0, 0.30, 0), _hide.y, -look, 2.1, 0.62)
				"duck":                        # over the desk: you see his hat, and two hands
					_seat = _stand_at(_hide + Vector3(0, 1.05, 0), _hide.y, look.rotated(Vector3.UP, 0.38), 2.4, 1.22)
				_:
					_seat = _stand_at(_hide + Vector3(0, 0.42, 0), _hide.y, look, 1.9, 0.8)
			if how == "blanket":
				him.uncover(1.25)
		1:                                     # hands up, one of you on either side
			_place(him, _at, _out)
			him.uncovered()
			him.be("hands_up" if how in ["", "stand_in"] else "caught", 0.0)
			him.settle()
			_place(a, _at + _side * 0.95 - _out * 0.25, -_side)
			_place(b, _at - _side * 0.95 - _out * 0.35, _side)
			_me["st"] = {"speed": 0.0, "aim": 0.0}
			_mate["st"] = {"speed": 0.0, "aim": 0.0}
			_seat = _stand_at(_at + Vector3(0, 1.1, 0), _at.y, _out.rotated(Vector3.UP, 0.25), 2.9, 1.35, 1.0)
		2:                                     # down, and tied up: he lies across the picture
			_place(him, _at, _side)
			him.be("caught", 0.0)
			him.settle()
			him.be("tied", 0.75)
			_place(a, _at - _out * 0.66 - _side * 0.05, _out)
			_place(b, _at + _side * 1.45 - _out * 0.55, -_side + _out * 0.45)
			_me["st"] = {"speed": 0.0, "help": 1.0, "crouch": 1.0}
			_seat = _stand_at(_at + Vector3(0, 0.4, 0), _at.y, _out.rotated(Vector3.UP, 0.35), 2.5, 0.95, 0.85)
		3:                                     # and out
			him.be("dragged", 0.0)
			_me["st"] = {"speed": 0.0, "aim": 0.0, "slung": true}
			_mate["st"] = {"speed": 0.0, "aim": 0.0, "slung": true}
			_carry(0.0)
			him.settle()
			for i in 90:                       # the guns are on their backs already
				_hands()
				Soldiers.animate(a, _me["st"], 1.0 / 30.0)
				Soldiers.animate(b, _mate["st"], 1.0 / 30.0)
			var ahead := _far > _speed() * float(LONG[3]) + 2.2
			var from := _at + (_out * (_speed() * float(LONG[3]) + 2.2) if ahead else -_out * 2.3) + Vector3(0, 1.0, 0)
			_seat = _stand_at(_at + _out * 0.6 + Vector3(0, 1.0, 0), _at.y, _out if ahead else -_out, from.distance_to(_at + _out * 0.6), 1.25, 0.6)
	_talk()


func _speed() -> float:
	return clampf((_far - 1.3) / float(LONG[3]), 0.25, 1.05)


func _place(n: Node3D, p: Vector3, look: Vector3) -> void:
	n.global_position = _ground(p) if absf(_ground(p).y - _at.y) < 0.5 else Vector3(p.x, _at.y, p.z)
	n.rotation.y = atan2(-look.x, -look.z)


## The two of them left and right of him, a hand under each arm.
func _carry(gone: float) -> void:
	_place(him, _at + _out * gone, _out)
	_place(_me["node"], _at + _out * (gone + 0.06) + _side * 0.60, _out)
	_place(_mate["node"], _at + _out * (gone + 0.02) - _side * 0.60, _out)


func _hands() -> void:
	_me["st"]["grab_l"] = (_me["node"] as Node3D).to_local(him.arm(false))
	_mate["st"]["grab_r"] = (_mate["node"] as Node3D).to_local(him.arm(true))


func _talk() -> void:
	var l: Array = (WORDS.get(who, WORDS["scorn"]) as Array)[_cut]
	_who.text = ""
	_words.text = ""
	if l.is_empty():
		return
	_who.text = str(Villain.NAMES.get(who, "")) if l[0] == "he" else _sign(_me_kit if l[0] == "me" else _mate_kit)
	_words.text = str(l[1])
	game.calls.hush()
	game.calls.to_me(_who.text, str(l[1]), 5, "", 0.0)


func camera(dt: float) -> bool:
	if not _on:
		return false
	_t += dt
	var long: float = LONG[_cut]
	var k := clampf(_t / long, 0.0, 1.0)
	var first := _cut == (1 if how == "" else 0)
	_black.color.a = maxf(1.0 - smoothstep(0.0, 0.35, _t) if first else 0.0, smoothstep(long - 0.55, long - 0.05, _t) if _cut == LONG.size() - 1 else 0.0)
	_live(dt)
	var to := _at + Vector3(0, 1.1, 0)
	var fov := 50.0
	match _cut:
		0:
			to = _hide + Vector3(0, {"stand_in": 1.30, "duck": 0.98}.get(how, 0.36), 0) + (him.global_basis.z * 0.25 if how == "hide_under" else Vector3.ZERO)
			fov = lerpf(54.0, 44.0, smoothstep(0.0, 1.0, k))
		1:
			to = _at + Vector3(0, 1.22 if how in ["", "stand_in"] else 0.98, 0)
			fov = lerpf(54.0, 47.0, k)
		2:
			to = _at + _side * 0.15 + Vector3(0, 0.45, 0)
			fov = lerpf(56.0, 50.0, k)
		3:
			to = (him.global_position as Vector3) + Vector3(0, 0.95, 0)
			fov = 54.0
	game.cam.global_position = _seat
	if to.distance_to(_seat) > 0.1:
		game.cam.look_at(to, Vector3.UP)
	game.cam.fov = fov
	_fill.global_position = _seat + Vector3(0, 0.7, 0)
	if _t >= long:
		_next()
	return true


func _live(dt: float) -> void:
	_his_twin(false)
	match _cut:
		0:
			if _t > 1.3 and _once("up"):
				him.be("hands_up" if how == "stand_in" else "cower" if how == "blanket" else "caught" if how == "duck" else str(him.st["pose"]), 0.4)
		2:
			for q: Array in [[0.85, 1.5], [1.75, 1.7], [2.45, 1.4]]:          # wrists, ankles, and one from there to there
				if _t > float(q[0]) and _once("zip%s" % q[0]):
					game.bank.play("reload/pistol", _at, 2.0, q[1])
		3:
			var v := _speed() * smoothstep(0.0, 0.5, _t)
			_carry(((him.global_position as Vector3) - _at).dot(_out) + v * dt)
			for q in [_me, _mate]:
				q["st"]["speed"] = v
				q["st"]["move"] = Vector2(0, 1)
	him.tick(dt)
	if _cut == 3:
		_hands()
	for q in [_me, _mate]:
		if _cut == 1 or _cut == 2 and q == _mate:
			q["st"]["look_at"] = (q["node"] as Node3D).to_local(him.eyes())
		if (q["node"] as Node3D).visible:
			Soldiers.animate(q["node"], q["st"], dt)


## The one who walks behind you afterwards (captive.gd) is there already.
func _his_twin(seen: bool) -> void:
	if is_instance_valid(game.mission.prisoner):
		game.mission.prisoner.visible = seen


func _end() -> void:
	if _on:
		print("LINE the arrest is over after %.1f s" % _all_t)
		_his_twin(true)
		game.calls.hush()
		game.calls.lines.clear()
	super._end()


func _once(what: String) -> bool:
	if _said_it.has(what):
		return false
	_said_it[what] = true
	return true


func _process(dt: float) -> void:
	if not _on:
		return
	_all_t += dt
	if _all_t > LENGTH + 5.0:
		print("LINE the arrest took too long and was ended")
		_end()
