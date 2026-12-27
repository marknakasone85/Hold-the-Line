extends Node3D
## Flash, the slowest spy in the world (level 7; the owner: "somewhat cartoonish, you can bribe them with leaves, they can get
## into places, and they can take people out with a kind of giant sloth slap"). One leaf, one job. Look at something, press F:
##   a soldier          suddenly Flash is behind him; he tiptoes up, lifts one arm in slow motion, his hand grows, SLAP
##   something to blow up   he carries the bomb pack there and pats it; B sets it off
##   nothing            he goes up into the leaves and shows you everybody near where you look
## Nobody ever sees him move: he's gone in a puff of leaves and turns up where he's needed. Nothing can hurt him.
## In a fight he goes after one of them by himself now and then, without a leaf (two children, 2026-12-26: "you see the sloth but he is not
## fighting"), and a slap has a scene of its own: whoever sent him sees it from close by (Space skips it; nobody can hurt him meanwhile).
## Out of leaves he still does it: he only takes a nap afterwards.
##   setup(game, at)   look() -> Dictionary   order(what) -> what to tell the player ("" = he's off)   hint(), line()
##   perform(who, how)   a slap for everybody to see: "show" = he waves first, "lurk" = we look over that man's shoulder first
##   wait_at(p)          he's there already and waves                camera(dt), filming(), skip()      the scene, on this computer

signal slapped(who: Node)

const Animals := preload("res://scripts/battle/models_animal.gd")
const MOST := 9
const SEEN := 80.0
const HIT := 1.82                     # seconds after the slap starts (models_animal_flash.gd TIMES)
const LONG := 2.6
const WATCH := 28.0                   # seconds he marks everybody from up in the leaves
const NAP := 20.0                     # and this long he sleeps after a job without a leaf

var game: Node
var node: Node3D
var st := {"speed": 0.0, "slap": 0}
var leaves := 5
var nap := 0.0
var job := "idle"                     # idle gone tiptoe slap plant proud up; wait show lurk (see perform, wait_at)
var often := [15.0, 23.0]             # seconds between two of his own ideas
var _own_t := 16.0
var _own := false                     # this one is his own idea
var _all := false                     # everybody watches this one
var _paid := false                    # it cost a leaf
var _t := 0.0
var _who: Node = null
var _spot := Vector3.ZERO
var _yaw := 0.0
var _next := ""                       # what he does when he turns up
var _hit := false
var _said := 0
var _stars: Array = []                # [who, node, seconds left]
var _look_t := 0.0
var _seen := {}
var _mark_t := 0.0


func setup(g: Node, at: Vector3) -> void:
	game = g
	game.bank._sets.merge((load("res://scripts/line/sloth_sounds.gd") as GDScript).all(), true)
	node = Animals.build("flash" if Animals.kinds().has("flash") else "sloth", 0)
	add_child(node)
	node.global_position = at


func found_leaves() -> int:
	var n := mini(2, MOST - leaves)
	leaves += n
	if n > 0:
		nap = 0.0
	return n


## Has he time for you? (What he does by himself can wait, as long as his arm isn't up yet.)
func has_time() -> bool:
	return job in ["idle", "wait", "up"] or _own and not _all and job in ["gone", "tiptoe"]


# ---------------------------------------------------------------- what you look at
## Who sent him last (with friends that isn't always you).
var _for: Node = null

func whose() -> Node:
	return _for if is_instance_valid(_for) else game.me


## With friends (wire.gd): he lives on the host's computer, the others only see him.
func cast() -> Array:
	return [[node, st]]


var _was_there := true

func play(_i: int, doing: Dictionary, dt: float, _sp: float) -> void:
	_turn_stars(dt)
	if node.visible != _was_there:
		_was_there = node.visible
		_leaves(node.global_position)
	if node.visible:
		Animals.animate(node, doing, dt)


func look(by: Node = null) -> Dictionary:
	if not has_time():
		return {}
	if game.clock - _look_t < 0.12 and (by == null or by == game.me):
		return _seen
	_look_t = game.clock
	_seen = {}
	var eye: Vector3 = game.eyes_of(by)[0]
	var ahead: Vector3 = game.eyes_of(by)[1]
	var best := 0.0
	var all := []
	for u in game.foes():
		if (u.brain or u.copy and "guns" in u) and not u.kit_id in ["e_car", "e_truck", "e_heli"]:
			all.append({"kind": "soldier", "ref": u, "pos": u.global_position + Vector3(0, 1.1, 0), "wide": 0.9})
	for grp in game.mission._targets:
		for t in game.mission._targets[grp]:
			if t["up"] and game.uses.any(func(o): return str(o["id"]) == str(t["id"])):
				all.append({"kind": "bomb", "ref": t, "pos": (t["pos"] as Vector3) + Vector3(0, 1.0, 0), "wide": 2.4})
	for c in all:
		var to: Vector3 = (c["pos"] as Vector3) - eye
		var d := to.length()
		if d > SEEN or d < 1.0:
			continue
		var off := ahead.angle_to(to)
		var wide := 0.085 + 1.4 * float(c["wide"]) / d          # (generous: children don't aim like snipers)
		if off > wide:
			continue
		var k := 1.0 - off / wide
		if k > best:
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + to, 1))
			if h.is_empty() or (h["position"] as Vector3).distance_to(eye + to) < 3.0:
				best = k
				_seen = c
	return _seen


func hint() -> String:
	if not has_time():
		return ""
	var w := look()
	if w.is_empty():
		return ""
	if leaves <= 0 and nap > 0.0:
		return "Flash is having a nap: %d s. A leaf wakes him up" % ceili(nap)
	return "F: send Flash to slap him" if w["kind"] == "soldier" else "F: Flash carries the bomb there"


## For the card (helper.gd).
func card() -> Dictionary:
	var asleep := job in ["idle", "wait"] and leaves <= 0 and nap > 0.0
	return {"kind": "flash", "name": "Flash", "node": node, "high": 1.3, "card": true, "tag": false, "f": true, "ready": job in ["idle", "wait", "up"] and not asleep, "busy": false, "tell": "",
		"now": "naps: %d s. A leaf wakes him" % ceili(nap) if asleep else {"idle": "is ready", "wait": "is ready", "up": "is on the lookout", "proud": "is very pleased"}.get(job, "is on it"),
		"wait": nap if asleep else 0.0, "of": NAP, "did": "leaves: %d   (more on the trees)" % leaves, "meet": false}


func order(what: Dictionary, by: Node = null) -> String:
	if not has_time():
		return "Flash is on it. This is him hurrying."
	if leaves <= 0 and nap > 0.0:
		return "Flash is having a nap: %d s. Or find him a leaf: they hang on the trees" % ceili(nap)
	if job == "up" and what.is_empty():
		return "Flash is up there already. Look at a soldier, then press F"
	_for = by
	_own = false
	_all = false
	_paid = leaves > 0
	if _paid:
		leaves -= 1
	else:
		nap = NAP
	game.sound("ape/munch" if game.bank.has("ape/munch") else "step/grass", node.global_position, 0.0, 1.3)
	if what.is_empty():
		_spot = whose().global_position + game.eyes_of(whose())[1] * Vector3(1, 0, 1) * 26.0
		_go_to(Vector3(_spot.x, game.level.ground_at(_spot.x, _spot.z) + 7.0, _spot.z), "up")
		return ""
	if what["kind"] == "soldier":
		_who = what["ref"]
		_go_to(Vector3.INF, "tiptoe")
	else:
		_spot = what["ref"]["pos"]
		var from: Vector3 = whose().global_position - _spot
		from.y = 0.0
		_go_to(_near(_spot + from.normalized() * 2.0), "plant")
	return ""


# ---------------------------------------------------------------- his own ideas
## One of them who's busy with you, not too near and not too far.
func _by_himself(dt: float) -> void:
	if not game.playing or game.mission.step < 2:
		return
	_own_t -= dt
	if _own_t > 0.0:
		return
	_own_t = randf_range(often[0], often[1])
	var me: Vector3 = game.mission.lead.global_position if is_instance_valid(game.mission.lead) else game.me.global_position
	var all: Array = game.foes().filter(func(u): return u.brain and u.brain.awake and not u.kit_id in ["e_car", "e_truck", "e_heli"] and u.global_position.distance_to(me) < 38.0 and u.global_position.distance_to(me) > 5.0)
	if all.is_empty():
		_own_t = 4.0
		return
	all.sort_custom(func(a, b): return a.global_position.distance_squared_to(me) < b.global_position.distance_squared_to(me))
	_who = all[randi() % mini(4, all.size())]
	_own = true
	_all = false
	_for = null
	game.hud.note("Flash goes after one by himself")
	_go_to(Vector3.INF, "tiptoe")


## A slap that everybody watches (mission_jungle.gd): the whole thing, from before he goes.
func perform(who: Node, how: String) -> void:
	_who = who
	_own = true
	_all = true
	_for = null
	_t = 0.0
	job = how
	if how == "show":
		var b := Basis(Vector3.UP, float(game.me.ctl["yaw"]))
		var p := _near(game.me.global_position + b * Vector3(0.6, 0, -2.4))
		if p.distance_to(node.global_position) > 1.0:
			_leaves(p)
			node.global_position = p
		node.visible = true
		_yaw = _to(game.me.global_position)
	else:
		_leaves(node.global_position)
		node.visible = false


## He's there before you are.
func wait_at(p: Vector3) -> void:
	if job != "idle" and job != "wait":
		return
	_leaves(node.global_position)
	node.global_position = _near(p)
	node.visible = true
	job = "wait"
	_t = 0.0


# ---------------------------------------------------------------- the scene
var film := {}                        # {who, t, job, jt (since when he does that), pos, to}: the camera is with him now

func filming() -> bool:
	return not film.is_empty()


## (Whatever grows in between ducks: place_jungle_plants.gd part.)
func _part(a: Vector3, b: Vector3, r: float) -> void:
	for c in game.level.get_children():
		if c.has_method("part"):
			c.part(a, b, r)


func _over() -> void:
	if not film.is_empty():
		print("LINE Flash's scene is over after %.1f s" % film["t"])
	film = {}
	for c in game.level.get_children():
		if c.has_method("part"):
			c.close()


func watch(who: Node) -> void:
	film = {"who": who, "t": 0.0, "job": "", "jt": 0.0, "pos": Vector3.INF, "to": Vector3.INF}


func skip() -> void:
	if film.get("t", 0.0) > 0.5:
		_over()


func camera(dt: float) -> bool:
	if film.is_empty():
		return false
	film["t"] += dt
	film["jt"] += dt
	var who = film["who"]
	if job != film["job"]:
		film["job"] = job
		film["jt"] = 0.0
		if not (job == "slap" and film["pos"] != Vector3.INF or job == "proud"):          # one picture from the tiptoe to the stars
			film["pos"] = Vector3.INF
	var t: float = film["jt"]
	if film["t"] > 13.0 or job == "proud" and t > 1.0 or job in ["idle", "wait"] and film["t"] > 0.6 or not is_instance_valid(who):
		_over()
		return false
	var cam: Camera3D = game.cam
	var pos: Vector3 = film["pos"]
	var to: Vector3 = film["to"]
	var fov := 50.0
	match job:
		"show":                               # his face
			var f := -node.global_basis.z
			pos = node.global_position + f * lerpf(1.9, 1.5, minf(1.0, t)) + f.cross(Vector3.UP) * 0.35 + Vector3(0, 0.95, 0)
			to = node.global_position + Vector3(0, 0.72, 0)
			fov = 42.0
		"lurk", "gone":                       # over that man's shoulder: this is who it's about
			var f: Vector3 = -who.global_basis.z
			pos = _open_to(who.global_position + Vector3(0, 1.45, 0), who.global_position - f * lerpf(2.5, 2.1, minf(1.0, t)) + f.cross(Vector3.UP) * 0.75 + Vector3(0, 1.85, 0))
			to = who.global_position + f * 6.0 + Vector3(0, 1.1, 0)
			fov = 58.0
			if film["pos"] == Vector3.INF:
				film["pos"] = pos
				_part(pos, pos + f * 0.8, 1.7)
				_part(pos, who.global_position + f * 1.5, 1.0)
		_:                                    # from the side he slaps from: the other one flies away from us
			if pos == Vector3.INF:
				var mid: Vector3 = (who.global_position + node.global_position) * 0.5
				var ahead: Vector3 = who.global_position - node.global_position
				ahead.y = 0.0
				ahead = ahead.normalized() if ahead.length() > 0.1 else -node.global_basis.z
				var right := ahead.cross(Vector3.UP)
				to = mid + Vector3(0, 0.95, 0)
				var best := 0.0
				for q: Vector3 in [right * 3.3 + ahead * 0.5, right * 2.7 + ahead * 1.9, right * 2.7 - ahead * 1.7, right * -3.0 + ahead * 1.6, ahead * 3.6 + right * 0.6, right * -2.6 - ahead * 1.9]:
					var p := _open_to(to, to + q + Vector3(0, 0.55, 0))
					if p.distance_to(to) > best + 0.35:
						best = p.distance_to(to)
						pos = p
				film["pos"] = pos
				film["to"] = to
				_part(pos, pos + (to - pos) * 0.3, 1.9)          # (a big leaf right in front of the lens is worse than a bush)
				_part(pos, node.global_position, 0.9)
				_part(pos, who.global_position, 0.9)
				_part(node.global_position, who.global_position, 0.8)
			fov = lerpf(56.0, 47.0, clampf(t / HIT, 0.0, 1.0)) if job == "slap" else 56.0 if job == "tiptoe" else 47.0
	var j: float = game._shake * game._shake * 0.05
	cam.global_position = pos
	if pos.distance_to(to) > 0.1:
		cam.look_at(to + Vector3(sin(t * 47.0), cos(t * 41.0), 0) * j, Vector3.UP)
	cam.fov = fov
	return true


## As near to `p` as the camera gets from `from` without going through a wall.
func _open_to(from: Vector3, p: Vector3) -> Vector3:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, p, 1))
	return p if h.is_empty() else (h["position"] as Vector3).lerp(from, 0.12)


# ---------------------------------------------------------------- being somewhere else
func _near(p: Vector3) -> Vector3:
	return game.level.near(p) if game.level.has_method("near") else p


## Gone, in a puff of leaves. `next` is what he does where he turns up.
func _go_to(p: Vector3, next: String) -> void:
	_leaves(node.global_position)
	node.visible = false
	_spot = p if p != Vector3.INF else _spot
	_next = next
	job = "gone"
	_t = 0.0


func _behind(u: Node, d: float) -> Vector3:
	var back := Vector3(sin(u.rotation.y), 0, cos(u.rotation.y))
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0]:
		var q := _near(u.global_position + back.rotated(Vector3.UP, a) * d)
		if q.distance_to(u.global_position) > d * 0.55 and absf(q.y - u.global_position.y) < 1.0:
			return q
	return _near(u.global_position + back * d)


func _physics_process(dt: float) -> void:
	if game == null or game.me == null or game.wire and not game.wire.host:
		return
	_t += dt
	nap = maxf(0.0, nap - dt)
	_turn_stars(dt)
	st["speed"] = 0.0
	st["sneak"] = false
	st["plant"] = false
	st["hang"] = false
	st["wave"] = false
	match job:
		"idle":
			_idle()
			_by_himself(dt)
		"wait":
			var them: Node = game.mission.nearest_of_us(node.global_position)
			_yaw = _to(them.global_position)
			st["wave"] = fmod(_t, 7.0) > 3.0
			_by_himself(dt)
			if them.global_position.distance_to(node.global_position) < 7.0 and _t > 3.0 or _t > 150.0:
				job = "idle"
				_t = 0.0
		"show", "lurk":
			st["wave"] = job == "show" and _t > 0.2
			if is_instance_valid(_who):
				_still(_who)
			if _t > (1.9 if job == "show" else 1.6):
				_go_to(Vector3.INF, "tiptoe")
		"gone":
			if _all and is_instance_valid(_who):
				_still(_who)
			if _t > 0.8:
				_turn_up()
		"tiptoe":
			_tiptoe(dt)
		"slap":
			_slap(dt)
		"plant":
			st["plant"] = true
			_yaw = _to(_spot)
			if _t > 1.8:
				var n := node.global_position - node.global_basis.z * 0.59
				game.shots.plant(whose(), Vector3(n.x, node.global_position.y + 0.05, n.z), Vector3.UP)
				game.hud.banner("Flash has put it there!", "Wait until he's gone. Then press B.")
				_home()
		"proud":
			st["wave"] = _t > 0.5
			if _t > 1.7:
				_home()
		"up":
			st["hang"] = true
			st["wave"] = true
			_mark_t -= dt
			if _mark_t <= 0.0:
				_mark_t = 1.5
				var p := node.global_position
				game.mark_enemies(Vector3(p.x, game.level.ground_at(p.x, p.z), p.z), 42.0, 2.6)
			if _t > WATCH:
				_home()
	if node.visible:
		node.rotation.y = lerp_angle(node.rotation.y, _yaw, minf(1.0, dt * 5.0))
		Animals.animate(node, st, dt)


func _to(p: Vector3) -> float:
	return atan2(node.global_position.x - p.x, node.global_position.z - p.z)


## A step behind you, whenever you look round.
func _idle() -> void:
	var me: Vector3 = game.me.global_position
	_yaw = _to(me)
	if node.global_position.distance_to(me) > 13.0 and not _seen_by_you(node.global_position):
		var b := Basis(Vector3.UP, float(game.me.ctl["yaw"]))
		var q := _near(me + b * Vector3(1.8, 0, 3.2))
		if not _seen_by_you(q):
			node.global_position = q
	st["sit"] = _t > 4.0


func _seen_by_you(p: Vector3) -> bool:
	return game.cam.is_position_in_frustum(p + Vector3(0, 0.5, 0)) and p.distance_to(game.cam.global_position) < 60.0


func _home() -> void:
	var b := Basis(Vector3.UP, float(game.me.ctl["yaw"]))
	_go_to(_near(game.me.global_position + b * Vector3(1.8, 0, 3.0)), "idle")


func _turn_up() -> void:
	if _next == "tiptoe":
		if not is_instance_valid(_who) or not _who.alive:
			if not _own and _paid:
				leaves += 1                    # somebody else was quicker: he keeps the leaf for later
			elif not _own:
				nap = 0.0
			_home()
			return
		_spot = _behind(_who, 2.6)
	node.global_position = _spot
	node.visible = true
	_leaves(_spot)
	job = _next
	_t = 0.0
	if job == "tiptoe":
		_yaw = _to(_who.global_position)
		node.rotation.y = _yaw
	elif job == "up":
		_mark_t = 0.0
		game.calls.say(game.mission._who("engineer"), "Flash is up there. He's waving. Look for the red marks!", 4, "flash_up", 10.0)


func _tiptoe(dt: float) -> void:
	if not is_instance_valid(_who) or not _who.alive:
		_home()
		return
	_still(_who)
	st["sneak"] = true
	st["speed"] = 0.9
	var to: Vector3 = _who.global_position - node.global_position
	to.y = 0.0
	_yaw = _to(_who.global_position)
	if to.length() < 1.35:
		job = "slap"
		_t = 0.0
		_hit = false
		st["slap"] = int(st["slap"]) + 1
		game.sound("sloth/up", node.global_position, 6.0)
		if not _own:
			game.mission.slap_seen(whose(), _who)
		if game.near_camera(node.global_position, 60.0) and _said % 3 == 0:
			game.calls.say(game.mission._who("medic"), ["Wait for it...", "Here it comes. Eventually.", "I can't look. I can't NOT look."][(_said / 3) % 3], 4, "flash_wait", 6.0)
		_said += 1
		return
	var p := node.global_position + to.normalized() * 0.9 * dt * (1.0 if _t < 4.0 else 2.5)
	var g: Dictionary = game.ground_under(p + Vector3(0, 0.6, 0))
	if not g.is_empty():
		p.y = g["position"].y
	node.global_position = p


## Whoever is about to be slapped has a feeling somebody's behind him, but he can't put his finger on it.
func _still(u: Node) -> void:
	if u.brain:
		u.brain.puzzled(0.4)


func _slap(_dt: float) -> void:
	if not _hit:
		if is_instance_valid(_who) and _who.alive:
			_still(_who)
			if _who.global_position.distance_to(node.global_position) > 2.6:          # pushed away by somebody: up close again
				node.global_position = _behind(_who, 1.3)
			_yaw = _to(_who.global_position)
		if _t >= HIT:
			_hit = true
			game.sound("sloth/slap", node.global_position, 14.0)
			game.shake(node.global_position, 5.0)
			if is_instance_valid(_who) and _who.alive:
				var side: Vector3 = node.global_basis.x * -1.0 - node.global_basis.z * 0.5
				_who.fling(side.normalized() * 8.5 + Vector3(0, 5.0, 0), whose().uid if not _own else 0, "sloth")
				if _own:
					game.hud.note("SLAP! Flash got one")
				_give_stars(_who)
				slapped.emit(_who)
			for u in game.foes():              # whoever saw that needs a moment
				if u.brain and u.global_position.distance_to(node.global_position) < 11.0:
					u.brain.scare(node.global_position, 2.5)
	if _t > LONG:
		job = "proud"
		_t = 0.0


# ---------------------------------------------------------------- leaves and stars
func _leaves(p: Vector3) -> void:
	if game.fx == null or not game.near_camera(p, 90.0):
		return
	for i in 10:
		game.fx._puff(p + Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 1.1), randf_range(-0.4, 0.4)), Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)),
			Color(0.32, 0.52, 0.18, 0.75), 0.12, 0.5, randf_range(0.5, 1.1), 0.3, 2.5, 0.0, 3.0)


static var _star_mesh: ArrayMesh


static func _star() -> ArrayMesh:
	if _star_mesh:
		return _star_mesh
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.012, 0.012]:
		for i in 10:
			for v in [Vector3(0, 0, z * 2.0)] + [i, i + 1].map(func(k): return Vector3(sin(TAU * k / 10.0), cos(TAU * k / 10.0), 0) * (0.085 if k % 2 == 0 else 0.036)):
				s.add_vertex(v)
	s.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.86, 0.2)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.15)
	m.emission_energy_multiplier = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.set_material(m)
	_star_mesh = s.commit()
	return _star_mesh


## Five of them go round his head.
func _give_stars(u: Node) -> void:
	var n := Node3D.new()
	for i in 5:
		var m := MeshInstance3D.new()
		m.mesh = _star()
		m.position = Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.32
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	add_child(n)
	_stars.append([u, n, 4.5])
	game.sound("sloth/stars", u.global_position, 2.0)


func _turn_stars(dt: float) -> void:
	for s in _stars.duplicate():
		s[2] = float(s[2]) - dt
		var n: Node3D = s[1]
		if float(s[2]) <= 0.0 or not is_instance_valid(s[0]):
			n.queue_free()
			_stars.erase(s)
			continue
		# he flies first; then he sits (FAMILY) or lies there
		var head: Vector3 = s[0].global_position + Vector3(0, 1.8 if float(s[2]) > 3.9 else (1.12 if not Settings.blood else 0.5), 0)
		n.global_position = head
		n.rotation.y += dt * 4.5
		for c in n.get_children():
			(c as Node3D).rotation.y -= dt * 7.0
