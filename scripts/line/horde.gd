extends Node3D
## Hundreds of Scorn's soldiers at once, for the end of the story: they pour out of the tunnels in the mountain and run up the roads, with trucks
## and tanks behind them (the owner, 2027-01-01: "infantry rushes up the hill first, there are many tanks etc behind them but they don't come into play,
## the air support gets them"): a bullet only makes sparks on a tank. They look like everybody else (horde_look.gd), each runs in his own step, and you can hit every single one of them: bullets
## (shots.gd asks `hit`), grenades, rockets and the jets' bombs (`fall`). Whoever falls lies there for a while, and another one comes out of the
## mountain. At the top they shoot at you; the mission turns some of them into real soldiers (`first_up`, `gone`).
##   setup(game, ways, each)      ways: roads as lists of points; each: how many people a road
##   hit(from, dir, reach, more) -> {id, p, d} or {truck, p, d}      who a bullet meets first
##   shot(id, dmg, dir) -> bool   he's hit: does he fall?            down([ids], from)   they fall, on every computer
##   fall(p, r) -> int            an explosion: whoever is within r is thrown up and gone; trucks burn
##   left() how many are on their way      front() how close the first one is to the end of his road (0..1)      near_top(m) how many within m of it
## With friends every computer runs its own (the same people at the same places, `seed()` before setup); the host says who falls.

const Look := preload("res://scripts/line/horde_look.gd")
const TruckModel := "res://scripts/line/truck_model.gd"
const Models := preload("res://scripts/battle/models.gd")
## What drives behind the first ones on every road, from the front to the back.
const COLUMN := ["truck", "mbt", "light_tank", "truck", "mbt"]
const APART := 13.5
const RUN := Look.PACE
const ROWS := 5                       # abreast, at their front line
const LANES := [-2.9, -1.3, 1.4, 2.9, 0.1, -2.1, 0.8, 2.2, -0.6]
const LIE := 7.0                      # seconds somebody lies there
enum {INSIDE, RUNS, STANDS, DOWN, FLIES}
const ARMOUR := 5                     # the kind (horde_look.gd KINDS) that takes more

var game: Node
var look: Node3D
var ways: Array = []                 # {way, len, to: how long it is up to each point}
var trucks: Array = []               # {node, way, s, hp, up, kind (COLUMN), blasts}: the trucks and the tanks
var focus := Vector3.ZERO            # what they want up there: they look at it
var stream := true                   # for everybody who falls another one comes
var stopped := 0                     # so many have fallen
var line := 200.0                    # how far from the top their front line is (the mission moves it)
var gap := 2.3                       # metres from one row to the next behind it
var pace := 1.0:
	set(v):
		if absf(v - pace) > 0.001:       # (their steps go on from where they are)
			for i in n:
				if state[i] == RUNS:
					t0[i] = _t - (_t - t0[i]) * pace / v
			pace = v
var n := 0
var road := PackedInt32Array()
var kind := PackedInt32Array()
var state := PackedInt32Array()
var s := PackedFloat32Array()          # metres along his road
var x := PackedFloat32Array()          # metres to the side of its middle
var lane := PackedFloat32Array()
var quick := PackedFloat32Array()
var lim := PackedFloat32Array()        # no further than this: somebody stands there
var row := PackedInt32Array()
var dash := PackedByteArray()          # he runs for the top, whatever the others do
var t0 := PackedFloat32Array()         # since when he does what he does
var clip := PackedInt32Array()
var hp := PackedFloat32Array()
var lives := PackedInt32Array()
var pos := PackedVector3Array()
var yaw := PackedFloat32Array()
var dy := PackedFloat32Array()         # how much higher the ground is than the line of the road
var vel := PackedVector3Array()
var shade := PackedFloat32Array()
var _t := 0.0
var _tick := 0
var _home := false
var _us: Array = []                  # where you and your squad are: nobody runs through you
var _clips: Array = []
var _shots_t := 0.0
var _dust_t := 0.0
var _step_t := 0.0
var _flash: Array = []
var _flash_i := 0
var _lights: Array = []
var _flares: Array = []              # {light, ball, at, t}: they hang over the roads, so that you see who comes


func setup(g: Node, roads: Array, each := 60) -> void:
	game = g
	_clips = ["run", "shoot", "kneel", "ready", "fly", "fall0", "fall1", "fall2", "out"].map(func(c): return Look.CLIPS[c])
	look = Look.new()
	add_child(look)
	look.setup(each * roads.size())
	var tm := load(TruckModel) as GDScript
	for w in roads:
		var way := PackedVector3Array(w)
		var to := PackedFloat32Array([0.0])
		for i in way.size() - 1:
			to.append(to[i] + way[i].distance_to(way[i + 1]))
		ways.append({"way": way, "len": to[-1], "to": to})
		focus = way[-1]
	n = each * ways.size()
	road.resize(n)
	kind.resize(n)
	state.resize(n)
	s.resize(n)
	x.resize(n)
	lane.resize(n)
	quick.resize(n)
	lim.resize(n)
	row.resize(n)
	dash.resize(n)
	t0.resize(n)
	clip.resize(n)
	hp.resize(n)
	lives.resize(n)
	pos.resize(n)
	yaw.resize(n)
	dy.resize(n)
	vel.resize(n)
	shade.resize(n)
	for i in n:
		var w := i / each
		var j := i % each
		road[i] = w
		lives[i] = 0
		_fresh(i)
		# they come in bunches, with a gap after each
		s[i] = -float(j / 5) * 2.3 - float(j / 20) * 4.0 - _luck(i, 3) * 1.6
	for w in ways.size():
		for k in COLUMN.size():
			var tn: Node3D = tm.build() if COLUMN[k] == "truck" else Models.build_vehicle(COLUMN[k], 0, "black")
			add_child(tn)
			tn.visible = false
			if COLUMN[k] != "truck":
				var gun := tn.get_node_or_null("Turret/Gun") as Node3D
				if gun:
					gun.rotation.x = 0.10
			trucks.append({"node": tn, "way": w, "s": -30.0 - APART * k - 5.0 * (w % 3), "hp": 620.0, "up": true, "kind": COLUMN[k], "blasts": 5, "v": 0.0})
	for i in 5:
		var m := Marker3D.new()
		add_child(m)
		_flash.append(m)
	if DisplayServer.get_name() != "headless":          # light falls out of the tunnels: you see them come
		for w in ways:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.70, 0.42)
			l.light_energy = 5.0
			l.omni_range = 26.0
			l.omni_attenuation = 1.1
			l.shadow_enabled = false
			add_child(l)
			l.global_position = _on(w, 13.0)[0] + Vector3(0, 4.6, 0)
			_lights.append(l)


## Flares go up over the roads and hang there.
func light_up() -> void:
	if DisplayServer.get_name() == "headless" or not _flares.is_empty():
		return
	for k in ways.size():
		var w: Dictionary = ways[k]
		for d: float in [24.0, 62.0]:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.93, 0.80)
			l.light_energy = 0.0
			l.omni_range = 46.0
			l.omni_attenuation = 0.75
			l.light_specular = 0.3
			l.shadow_enabled = false
			add_child(l)
			var ball := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.16
			sm.height = 0.32
			sm.radial_segments = 10
			sm.rings = 5
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.95, 0.82)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.92, 0.75)
			m.emission_energy_multiplier = 9.0
			ball.mesh = sm
			ball.material_override = m
			ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			l.add_child(ball)
			_flares.append({"light": l, "at": _on(w, float(w["len"]) - d)[0], "t": -0.35 * _flares.size(), "k": k})


func _flare(f: Dictionary, dt: float) -> void:
	f["t"] = float(f["t"]) + dt
	var t: float = f["t"]
	var l: OmniLight3D = f["light"]
	l.visible = t > 0.0
	if t <= 0.0:
		return
	var up := 1.0 - pow(1.0 - minf(t / 1.3, 1.0), 2.0)                # up in a second, then down for two minutes
	l.global_position = (f["at"] as Vector3).lerp(focus, 1.0 - up) + Vector3(sin(t * 0.7 + f["k"]) * 1.2, 2.0 + 21.0 * up - maxf(0.0, t - 1.3) * 0.05, cos(t * 0.53) * 1.2)
	l.light_energy = (3.4 if t > 1.2 else 1.0) * (0.92 + 0.08 * sin(t * 31.0) + 0.05 * sin(t * 47.0))
	if (_tick + int(f["k"]) * 3) % 9 == 0 and game.fx:
		game.fx._puff(l.global_position + Vector3(0, 0.3, 0), Vector3(0.3, 0.6, 0.1), Color(0.75, 0.74, 0.72, 0.35), 0.25, 1.4, 2.4, -0.02, 1.0, 0.0, 1.0)


## The same for somebody on every computer, whatever happened in between.
func _luck(i: int, k: int) -> float:
	return float(hash(Vector3i(i, k, lives[i])) % 10007) / 10007.0


func _fresh(i: int) -> void:
	kind[i] = [0, 1, 2, 3, 0, 1, 4, 3, 2, 5, 1, 6][(i * 7 + lives[i] * 5) % 12]
	state[i] = RUNS
	lane[i] = LANES[(i + lives[i]) % LANES.size()] + (_luck(i, 1) - 0.5) * 0.5
	x[i] = lane[i]
	quick[i] = 0.94 + 0.13 * _luck(i, 2)
	hp[i] = 95.0 if kind[i] == ARMOUR else 20.0
	lim[i] = 1e6
	row[i] = 99
	dash[i] = 0
	t0[i] = _t - 3.0 * _luck(i, 4)
	clip[i] = 0
	shade[i] = 0.92 + 0.22 * _luck(i, 5)
	dy[i] = -999.0
	pos[i] = Vector3(0, -500, 0)


## So many metres further along, all of them (they were on their way before you saw them).
func ahead(d: float) -> void:
	for i in n:
		s[i] += d
	for t in trucks:
		t["s"] = float(t["s"]) + d


## While nobody was looking (the pictures of the mountain) they've come up nearly all the way: a dense crowd at the front, thinner behind, back to the tunnels.
func close_in() -> void:
	for k in ways.size():
		var l: float = ways[k]["len"]
		var first := l - line - 9.0
		var keys := PackedInt64Array()
		for i in n:
			if road[i] == k and (state[i] == RUNS or state[i] == STANDS):
				keys.append(int((500.0 - s[i]) * 100.0) * 4096 + i)
		keys.sort()
		for q in keys.size():
			var i := int(keys[q] % 4096)
			s[i] = first - pow(float(q) / keys.size(), 1.7) * (first - 6.0) - 1.2 * _luck(i, 11)
			lim[i] = 1e6
			dy[i] = -999.0
		var d := 30.0
		for t in trucks:
			if t["way"] == k and t["up"]:
				t["s"] = maxf(float(t["s"]), first - d)
				d += APART


## Whoever is left has had enough: they turn round and run home.
func flee() -> void:
	_home = true
	stream = false
	pace = 1.5
	for i in n:
		if state[i] == STANDS:
			state[i] = RUNS
			clip[i] = 0
			t0[i] = _t - _luck(i, 4)


## A place on a road, and which way it goes there.
func _on(w: Dictionary, d: float) -> Array:
	var to: PackedFloat32Array = w["to"]
	var way: PackedVector3Array = w["way"]
	d = clampf(d, 0.0, float(w["len"]))
	var i := clampi(to.bsearch(d) - 1, 0, way.size() - 2)
	var f := (way[i + 1] - way[i]) / maxf(to[i + 1] - to[i], 0.001)
	return [way[i] + f * (d - to[i]), f]


# ================================================================= every step
func _physics_process(dt: float) -> void:
	if game == null:
		return
	_t += dt
	_tick += 1
	_line_up(_tick % ways.size())
	_drive(dt)
	var v := RUN * pace
	_us = game.people().filter(func(u): return u.alive).map(func(u): return u.global_position) + game.squad().map(func(u): return u.global_position)
	for i in n:
		match state[i]:
			RUNS, STANDS:
				_walk(i, v, dt)
			DOWN:
				var t := _t - t0[i]
				var gentle: bool = clip[i] == 8
				if t < 0.45 and vel[i] != Vector3.ZERO:              # still moving on as he falls
					pos[i] += vel[i] * dt * (1.0 - t / 0.45)
				if gentle and t > 1.15:                               # FAMILY: he sits down, and he's gone in a puff of dust
					_puff(pos[i], 3)
					_again(i)
				elif t > LIE:
					pos[i].y -= dt * 0.35
					if t > LIE + 1.4:
						_again(i)
			FLIES:
				vel[i].y -= 13.0 * dt
				pos[i] += vel[i] * dt
				var low: float = game.level.ground_at(pos[i].x, pos[i].z) if vel[i].y < 0.0 else -1e6
				if pos[i].y < low:
					pos[i].y = low
					_puff(pos[i], 2)
					state[i] = DOWN
					clip[i] = 5 + i % 3
					vel[i] = Vector3.ZERO
					t0[i] = _t - 1.15                 # lies there
	for f in _flares:
		_flare(f, dt)
	if game.wire and Settings.has_arg("probe") and int(game.clock / 4.0) != int((game.clock - dt) / 4.0):          # (the test compares it with the other computer's)
		var where := []
		for i in range(0, n, maxi(1, n / 24)):
			where.append("%d:%d:%.1f" % [i, lives[i], s[i]])
		print("LINE army c=%d stopped=%d left=%d line=%.1f trucks=%d where=%s" % [int(game.clock / 4.0), stopped, left(), line, trucks.filter(func(t): return t["up"]).size(), ",".join(where)])
	if DisplayServer.get_name() != "headless" and game.fx:
		_dust(dt)


func _walk(i: int, v: float, dt: float) -> void:
	var w: Dictionary = ways[road[i]]
	if _home:
		s[i] -= v * quick[i] * dt
		if s[i] < 0.0:
			state[i] = INSIDE
			return
	elif _blocked(i):
		if state[i] == RUNS:
			state[i] = STANDS
			clip[i] = 1
			t0[i] = _t
		_look_up(i)
		return
	elif s[i] < lim[i] - 0.02:
		s[i] = minf(lim[i], s[i] + v * quick[i] * dt)
		if state[i] == STANDS:                          # the line has moved on: after a moment he runs up to it, not with every step
			if lim[i] - s[i] < 1.6 + 2.6 * _luck(i, 10) and dash[i] == 0:
				s[i] -= v * quick[i] * dt
				_look_up(i)
				return
			state[i] = RUNS
			clip[i] = 0
			t0[i] = _t - _luck(i, 4)
	elif state[i] == RUNS:
		state[i] = STANDS
		clip[i] = (1 if (i + lives[i]) % 3 != 0 else 2) if row[i] < 3 else 3
		t0[i] = _t - _luck(i, 4) * 0.4
	if s[i] < 0.0:
		return
	if state[i] == STANDS and (_tick + i) % 8 != 0:          # (he doesn't move: nothing to work out)
		_look_up(i)
		return
	var a := _on(w, s[i])
	var d: Vector3 = a[1]
	var side := lane[i]
	for t in trucks:                                # round the trucks
		if t["way"] == road[i] and absf(float(t["s"]) - s[i] + 1.0) < 6.5 and absf(side) < 2.8 and (t["node"] as Node3D).visible:
			side = (2.3 if t["kind"] == "truck" else 2.85) * (1.0 if side >= 0.0 else -1.0)
	x[i] = move_toward(x[i], side, 2.4 * dt)
	var p: Vector3 = a[0] + Vector3(-d.z, 0, d.x).normalized() * x[i]
	if dy[i] < -900.0 or (_tick + i) % 11 == 0:
		var g: float = game.level.ground_at(p.x, p.z) - p.y
		dy[i] = clampf(g, -2.5, 2.5) if dy[i] < -900.0 or absf(g) > 2.5 else lerpf(dy[i], g, 0.6)
	p.y += dy[i]
	pos[i] = p
	var to := focus - p if state[i] == STANDS else -d if _home else d
	var want := atan2(-to.x, -to.z)
	yaw[i] = want if s[i] < v * dt * 2.0 else lerp_angle(yaw[i], want, minf(1.0, dt * 6.0))


## One of you is right in front of him.
func _blocked(i: int) -> bool:
	for p: Vector3 in _us:
		var d := p - pos[i]
		if absf(d.x) < 1.7 and absf(d.z) < 1.7 and absf(d.y) < 1.5 and d.length_squared() < 2.6:
			return true
	return false


func _look_up(i: int) -> void:
	var to := focus - pos[i]
	yaw[i] = lerp_angle(yaw[i], atan2(-to.x, -to.z), 0.12)


## These run for the top now.
func rush(ids: Array) -> void:
	for i: int in ids:
		if i >= 0 and i < n and (state[i] == RUNS or state[i] == STANDS):
			dash[i] = 1
			lim[i] = float(ways[road[i]]["len"]) - 0.4


## So many are on their way to the top right now, or have got there.
func rushing() -> int:
	var c := 0
	for i in n:
		if dash[i] == 1 and (state[i] == RUNS or state[i] == STANDS):
			c += 1
	return c


## Some of the first ones on road k, for `rush`.
func first_of(k: int, many: int) -> Array:
	var out := []
	for i in n:
		if road[i] == k and row[i] < 3 and dash[i] == 0 and (state[i] == RUNS or state[i] == STANDS) and s[i] > float(ways[k]["len"]) - line - 12.0:
			out.append(i)
			if out.size() >= many:
				break
	return out


## Who stands where on road k: the first ones at their front line, the next ones behind them.
func _line_up(k: int) -> void:
	var w: Dictionary = ways[k]
	var keys := PackedInt64Array()
	for i in n:
		if road[i] == k and dash[i] == 0 and (state[i] == RUNS or state[i] == STANDS):
			keys.append(int((500.0 - s[i]) * 100.0) * 4096 + i)
	keys.sort()
	for q in keys.size():
		var i := int(keys[q] % 4096)
		row[i] = q / ROWS
		lim[i] = maxf(s[i], float(w["len"]) - 0.6 - line - float(q / ROWS) * gap - gap * 0.7 * _luck(i, 6))


## Somebody new, out of the mountain.
func _again(i: int) -> void:
	lives[i] += 1
	_fresh(i)
	if stream and not _home:
		s[i] = -2.0 - 16.0 * _luck(i, 7)
	else:
		state[i] = INSIDE


func _drive(dt: float) -> void:
	for t in trucks:
		if not t["up"] or _home:
			continue
		var w: Dictionary = ways[t["way"]]
		var stop := float(w["len"]) - maxf(line, 2.0) - 27.0          # behind the first ones, not in front of them: you want to see who comes
		for o in trucks:                              # behind the next one, also when that one burns
			if o != t and o["way"] == t["way"] and float(o["s"]) > float(t["s"]) and float(o["s"]) > 0.0:
				stop = minf(stop, float(o["s"]) - APART)
		var was: float = t["s"]
		t["s"] = maxf(was, minf(stop, was + RUN * 0.92 * pace * dt))
		var node: Node3D = t["node"]
		node.visible = float(t["s"]) > 0.0
		if not node.visible:
			continue
		if t["kind"] != "truck":              # its tracks turn
			var v: float = (float(t["s"]) - was) / maxf(dt, 0.001)
			if (v > 0.05 or float(t["v"]) > 0.05) and game.near_camera(node.global_position, 160.0):
				Models.animate_vehicle(node, {"speed": v}, dt)
			t["v"] = v
		var a := _on(w, t["s"])
		var d: Vector3 = a[1]
		var p: Vector3 = a[0]
		p.y = game.level.ground_at(p.x, p.z)
		node.global_position = p
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 3.0)) if was > 0.0 else atan2(-d.x, -d.z)
		node.rotation.x = lerp_angle(node.rotation.x, atan2(d.y, Vector2(d.x, d.z).length()), minf(1.0, dt * 3.0))          # the roads climb


func _process(_dt: float) -> void:
	if game == null or DisplayServer.get_name() == "headless":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	look.begin(cam)
	for i in n:
		if state[i] == INSIDE or s[i] < 0.0 and state[i] != DOWN and state[i] != FLIES:
			continue
		var run := clip[i] == 0
		var at := Transform3D(Basis(Vector3.UP, yaw[i]), pos[i])
		if state[i] == FLIES:                 # everybody tumbles in his own way
			var turn := Basis(Vector3(_luck(i, 12) - 0.5, 0.3, _luck(i, 13) - 0.5).normalized(), (_t - t0[i]) * (4.0 + 5.0 * _luck(i, 14)) * (1.0 if i % 2 == 0 else -1.0) + TAU * _luck(i, 15) * minf(1.0, (_t - t0[i]) * 4.0))
			at = Transform3D(turn * at.basis, pos[i] + Vector3(0, 1, 0) - turn * Vector3(0, 1, 0))
		look.show_one(kind[i], _clips[clip[i]], t0[i], (pace * quick[i] if run else 1.0), at, shade[i])
	look.done(_t)


# ================================================================= who is hit
## The first of them (or a truck) a bullet meets. more: so much wider than they are (a friend's shot, a moment late).
func hit(from: Vector3, dir: Vector3, reach: float, more := 0.0) -> Dictionary:
	var best := reach
	var who := -1
	var at := Vector3.ZERO
	var wide := 0.31 + more
	for i in n:
		if state[i] != RUNS and state[i] != STANDS or s[i] < 0.0:
			continue
		var to := pos[i] + Vector3(0, 0.9, 0) - from
		var d := to.dot(dir)
		if d < 0.3 or d > best + 1.0:
			continue
		var off := to - dir * d
		if off.length_squared() > 1.5:
			continue
		var q := Geometry3D.get_closest_points_between_segments(from, from + dir * (d + 1.5), pos[i] + Vector3(0, 0.25, 0), pos[i] + Vector3(0, 1.02 if clip[i] == 2 else 1.62, 0))
		if q[0].distance_to(q[1]) > wide:
			continue
		d = from.distance_to(q[0])
		if d < best:
			best = d
			who = i
			at = q[0]
	var truck := -1
	for k in trucks.size():
		var node: Node3D = trucks[k]["node"]
		if not node.visible:
			continue
		var f := node.to_local(from)
		var e := node.to_local(from + dir * (best + 0.01))
		var box := AABB(Vector3(-1.25, 0.3, -3.5), Vector3(2.5, 2.3, 7.0)) if trucks[k]["kind"] == "truck" else AABB(Vector3(-1.75, 0.3, -3.6), Vector3(3.5, 2.1, 7.2))
		var r = box.intersects_segment(f, e)
		if r is Vector3 and f.distance_to(r) < best:
			best = f.distance_to(r)
			truck = k
			at = node.to_global(r)
	if truck >= 0:
		return {"truck": truck, "p": at, "d": best}
	return {"id": who, "p": at, "d": best} if who >= 0 else {}


func shot(i: int, dmg: float) -> bool:
	if i < 0 or i >= n or state[i] != RUNS and state[i] != STANDS:
		return false
	hp[i] -= dmg
	return hp[i] <= 0.0


## They fall where they are. (On every computer: the host says who.)
func down(ids: Array, from: Vector3) -> void:
	for i: int in ids:
		if i < 0 or i >= n or state[i] != RUNS and state[i] != STANDS:
			continue
		var ran := state[i] == RUNS and not _home
		state[i] = DOWN
		t0[i] = _t
		stopped += 1
		if not Settings.blood:
			clip[i] = 8
			vel[i] = Vector3.ZERO
			continue
		var ahead_ := Vector3(-sin(yaw[i]), 0, -cos(yaw[i]))
		clip[i] = [5, 6, 7][(i + lives[i]) % 3]
		vel[i] = ahead_ * (2.6 if ran else 0.0) + ((pos[i] - from) * Vector3(1, 0, 1)).normalized() * 0.8


## A truck takes so much; true when that was the end of it.
func truck_shot(k: int, dmg: float) -> bool:
	if k < 0 or k >= trucks.size() or not trucks[k]["up"]:
		return false
	if trucks[k]["kind"] != "truck":          # not with that
		return false
	trucks[k]["hp"] = float(trucks[k]["hp"]) - dmg
	return float(trucks[k]["hp"]) <= 0.0


func truck_down(k: int) -> void:
	if k < 0 or k >= trucks.size() or not trucks[k]["up"]:
		return
	var t: Dictionary = trucks[k]
	t["up"] = false
	stopped += 6
	var node: Node3D = t["node"]
	var p: Vector3 = node.global_position
	var tank: bool = t["kind"] != "truck"
	if tank:
		Models.set_wrecked(node)
		_turret_off(node)
	else:
		(load(TruckModel) as GDScript).set_wrecked(node)
	if game.fx:
		if "max_wrecks" in game.fx:
			game.fx.max_wrecks = 40
		game.fx.explosion(p + Vector3(0, 1.0, 0), Vector3.UP, 4.6 if tank else 3.2, "ground")
		game.fx.wreck_fire(p + Vector3(0, 1.3, 0), 2.2 if tank else 1.6, 3600.0)
	game.bank.play("big/howitzer" if tank else "boom/cannon", p, 2.0, 0.85)


func is_tank(k: int) -> bool:
	return k >= 0 and k < trucks.size() and trucks[k]["kind"] != "truck"


## Its ammunition goes up, and the turret with it.
func _turret_off(node: Node3D) -> void:
	var tu := node.get_node_or_null("Turret") as Node3D
	if tu == null or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var from := tu.position
	var side := Vector3(randf_range(-3.4, 3.4), 0.55, randf_range(-3.0, 3.0))
	var high := randf_range(5.0, 9.0)
	var spin := Vector3(randf_range(-4.0, 4.0), randf_range(-5.0, 5.0), randf_range(2.4, 3.4))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(tu):
			tu.position = from.lerp(side, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
			tu.rotation = spin * k, 0.0, 1.0, 1.5)


## He isn't one of them any more: now he's a real soldier (the mission puts one there).
func gone(i: int) -> void:
	if i >= 0 and i < n and (state[i] == RUNS or state[i] == STANDS):
		_again(i)


## The first one who stands at the top of a road (-1: nobody does yet).
func first_up(k: int) -> int:
	for i in n:
		if road[i] == k and s[i] > float(ways[k]["len"]) - 1.5 and (state[i] == STANDS or state[i] == RUNS):
			return i
	return -1


func fall(p: Vector3, r: float) -> int:
	var c := 0
	for i in n:
		if state[i] != RUNS and state[i] != STANDS or s[i] < 0.0:
			continue
		var d := pos[i].distance_to(p)
		if d > r:
			continue
		c += 1
		if not Settings.blood or d > r * 0.7:
			down([i], p)
			continue
		stopped += 1
		state[i] = FLIES
		clip[i] = 4
		t0[i] = _t
		var away := ((pos[i] - p) * Vector3(1, 0, 1)).normalized()
		vel[i] = away * (2.5 + 5.0 * _luck(i, 8)) + Vector3(0, 5.5 + 5.0 * _luck(i, 9), 0)
	for k in trucks.size():
		var t: Dictionary = trucks[k]
		if t["up"] and (t["node"] as Node3D).visible and (t["node"] as Node3D).global_position.distance_to(p) < r + 2.5:
			if t["kind"] != "truck" and r < 9.0:          # a grenade or a rocket: five of them. A bomb from a jet: one
				t["blasts"] = int(t["blasts"]) - 1
				if int(t["blasts"]) > 0:
					continue
			truck_down(k)
			c += 6
	return c


# ================================================================= what you hear and see of them
func _puff(p: Vector3, many: int) -> void:
	if game.fx and game.near_camera(p, 90.0):
		for i in many:
			game.fx._puff(p + Vector3(randf_range(-0.4, 0.4), 0.4, randf_range(-0.4, 0.4)), Vector3(randf_range(-0.8, 0.8), 0.9, randf_range(-0.8, 0.8)), Color(0.7, 0.66, 0.6, 0.5), 0.3, 1.5, 0.9, 0.2, 2.0, 0.0, 1.0)


func _dust(dt: float) -> void:
	_dust_t -= dt
	_step_t -= dt
	if _dust_t <= 0.0:
		_dust_t = 0.05
		for k in 4:
			var i := randi() % n
			if state[i] == RUNS and s[i] > 0.0 and game.near_camera(pos[i], 110.0):
				game.fx._puff(pos[i] + Vector3(randf_range(-0.3, 0.3), 0.15, randf_range(-0.3, 0.3)), Vector3(randf_range(-0.5, 0.5), 0.35, randf_range(-0.5, 0.5)), Color(0.50, 0.42, 0.36, 0.30), 0.35, 1.9, 1.9, 0.02, 1.2, 0.0, 1.0)
	if _step_t <= 0.0:                                        # many boots
		_step_t = 0.07
		for k in 6:
			var i := randi() % n
			if state[i] == RUNS and s[i] > 0.0 and game.near_camera(pos[i], 60.0):
				game.bank.play("step/concrete", pos[i], 1.0, randf_range(0.75, 0.95))
				break


## One of them shoots: at `u`, from up to `far` metres, if he can see him. What it does is the mission's business; here it's the flash, the noise and the
## streak of light. Returns where the shot came from (INF: nobody could).
func shoot_at(u: Node, far: float) -> Vector3:
	var head: Vector3 = u.eye()
	for k in 14:
		var i := randi() % n
		if state[i] != RUNS and state[i] != STANDS or s[i] < 0.0 or row[i] > 5 and randf() < 0.6:
			continue
		var from := pos[i] + Vector3(0, 1.4, 0)
		if from.distance_to(head) > far or not game.clear_line(from, head):
			continue
		show_shot(from, head)
		return from
	return Vector3.INF


func show_shot(from: Vector3, head: Vector3) -> void:
	var miss := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.8), randf_range(-1, 1)).normalized() * randf_range(0.5, 2.0)
	var d := (head + miss - from).normalized()
	game.shots._tracer(from + d * 0.6, from + d * (from.distance_to(head) + 14.0), 0)
	game.bank.gun("rifle", from)
	var m: Marker3D = _flash[_flash_i]
	_flash_i = (_flash_i + 1) % _flash.size()
	m.look_at_from_position(from + d * 0.7, from + d * 2.0, Vector3.UP)
	if game.fx:
		game.fx.muzzle_flash(m, 0.8)


## Somebody `from` can see, for your squad to shoot at (INF: nobody).
func someone_for(from: Vector3, far: float) -> Vector3:
	for k in 16:
		var i := randi() % n
		if (state[i] == RUNS or state[i] == STANDS) and s[i] > 0.0:
			var p := pos[i] + Vector3(0, 1.15, 0)
			if p.distance_to(from) < far and game.clear_line(from, p):
				return p
	return Vector3.INF


func left() -> int:
	var c := 0
	for i in n:
		c += 1 if state[i] == RUNS or state[i] == STANDS else 0
	return c


func front() -> float:
	var best := 0.0
	for i in n:
		if state[i] == RUNS or state[i] == STANDS:
			best = maxf(best, s[i] / float(ways[road[i]]["len"]))
	return best


func near_top(m: float) -> int:
	var c := 0
	for i in n:
		if (state[i] == RUNS or state[i] == STANDS) and s[i] > float(ways[road[i]]["len"]) - m:
			c += 1
	return c
