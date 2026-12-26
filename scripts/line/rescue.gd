extends "res://scripts/line/farewell.gd"
## The end of level 7 (the owner's idea, 2026-12-26): "at the end you realize the reason the sloth is your ally is because you have defeated the
## people that captured its family, so there is a cut scene of the soldiers and flash the sloth rescuing flash's family and also saving their
## trees". By the burnt-out bulldozers: two cages, Flash at the bars, one last guard (and a hand behind him), the door opens; then the trees they
## had marked with red crosses, and at last all four of them up on their own branch. About 40 seconds, Space skips it.
##   play(game, "", "")   -> signal finished          camera(dt) -> true while it runs (as the goodbyes, farewell.gd)
## Places are [f, r] in metres: f towards the camera's side (the light), r to the camera's left, from the middle of the place.

const Sloth := preload("res://scripts/line/sloth.gd")
const Flash := preload("res://scripts/battle/models_animal_flash.gd")
const SHOTS := [7.2, 6.0, 6.8, 7.6, 7.4, 9.0]
const HIT := 3.35                  # in the third one: SLAP (the arm goes up 1.82 s before)
const BRANCH := 3.1                # metres above the ground
## [picture, second, who, what]
const LINES := [[0, 0.7, "engineer", "Two cages. So that's what the little keys are for."], [0, 4.0, "medic", "Flash? Do you know them?"],
	[1, 0.3, "medic", "It's his family! The Colonel took his whole family."], [1, 3.4, "heavy", "So that's why he helped us. And that's why he slaps so hard."],
	[2, 0.2, "The last guard", "Hands off those cages! They belong to the Colonel!"], [2, 4.5, "sniper", "He should have looked behind him."],
	[3, 0.3, "engineer", "There you go. Everybody out."], [3, 3.6, "heavy", "They'll be hugging till Tuesday. I'm not crying. YOU're crying."],
	[4, 0.4, "hq", "All call signs, Home Plate. Nobody cuts this forest down any more. That's official."], [4, 4.0, "medic", "And for every tree they took, we plant a new one."],
	[5, 0.6, "sniper", "He's waving. He started this morning."], [5, 4.6, "", "Flash came for his family. Now they all have their trees back."]]

var _c := Vector3.ZERO
var _right := Vector3.RIGHT
var _flash: Node3D
var _mama: Node3D
var _baby: Node3D
var _grandpa: Node3D
var _fst := {"speed": 0.0, "slap": 0}
var _mst := {"speed": 0.0}
var _bst := {"speed": 0.0}
var _gst := {"speed": 0.0, "sit": true}
var _cages: Array = []             # [node, door]
var _guard: Node3D
var _guard_st := {"speed": 0.0, "aim": 1.0, "weapon": "rifle"}
var _guard_v := Vector3.ZERO
var _crosses: Array = []           # [cross, its paint]
var _grove: Node3D
var _tree: Node3D
var _stars: Node3D
var _done := {}


func play(g: Node, _what: String, _nm: String) -> void:
	game = g
	_w = {"size": 1.0}
	for l in g.find_children("*", "DirectionalLight3D", true, false):
		_sun = (l as DirectionalLight3D).global_basis.z
		break
	_hide_everybody()
	_settle(g.mission._pt([219.0, 171.0]), [[[6.4, -2.4, 2.3], [0.0, 0.8, 0.8]], [[6.4, -2.4, 2.3], [0.0, -0.9, 0.8]], [[4.5, -0.7, 1.45], [0.0, 0.8, 0.8]], [[5.4, -1.6, 1.8], [0.0, 0.0, 1.0]],
		[[2.4, -0.4, 1.1], [0.4, 0.8, 0.6]], [[2.1, 3.4, 1.35], [3.5, 0.1, 1.2]], [[2.1, 3.4, 1.35], [4.7, 0.1, 0.6]], [[4.1, 0.6, 1.4], [1.2, 0.9, 0.5]], [[3.5, 0.1, 0.4], [0.0, 0.0, 0.4]], [[4.8, 0.1, 0.4], [0.0, 0.8, 0.4]]])
	_fill = OmniLight3D.new()
	_fill.light_color = Color(1.0, 0.93, 0.84)
	_fill.omni_range = 13.0
	_fill.omni_attenuation = 0.8
	_fill.light_energy = 1.2
	_fill.light_specular = 0.2
	add_child(_fill)
	_screen()
	_build()
	_was_fov = g.cam.fov
	_on = true
	_next()


## Here it happens: an open place near `p`, and which way the camera stands. Stumps and palms count: nothing may stand among them, and nothing
## between them and any place the camera goes to (`see`: [camera, what it looks at], as [f, r, height]).
func _settle(p: Vector3, see: Array) -> void:
	var flat := Vector3(_sun.x, 0, _sun.z)
	flat = flat.normalized() if flat.length() > 0.1 else Vector3(0, 0, -1)
	var space := get_world_3d().direct_space_state
	var best := [p, flat]
	var bk := -1e9
	for r: float in [0.0, 2.5, 5.0, 7.5, 10.0, 13.0]:
		for k in (1 if r == 0.0 else 12):
			var a := TAU * k / 12.0 + r
			var q: Vector3 = game.level.near(p + Vector3(cos(a) * r, 0, sin(a) * r))
			var near := 0.0
			for i in 14:                          # how far it is free, low down and at eye height
				var d := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0))
				for h: float in [0.35, 1.3]:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, h, 0), q + Vector3(0, h, 0) + d * 5.0, 1))
					near += (5.0 if hit.is_empty() else q.distance_to(hit["position"])) / 28.0
				near -= clampf(absf(game.level.ground_at(q.x + d.x * 2.5, q.z + d.z * 2.5) - q.y) - 0.12, 0.0, 1.0) * 0.6
			if near < 3.3:
				continue
			for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.35, -1.35, 2.0, -2.0, 2.7, -2.7]:
				_c = q
				_front = flat.rotated(Vector3.UP, turn)
				_right = -_front.cross(Vector3.UP)
				var free := 0.0
				for s in see:
					var to := _v(s[1])
					var from := _v(s[0])
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(to, from, 1))
					free += 1.0 if hit.is_empty() else to.distance_to(hit["position"]) / to.distance_to(from) - 1.0
				var score := free * 3.0 / see.size() + near * 0.8 - absf(turn) * 0.45 - r * 0.05
				if score > bk:
					bk = score
					best = [q, _front]
	_c = best[0]
	_at = _c
	_front = best[1]
	_right = -_front.cross(Vector3.UP)


func _v(a: Array) -> Vector3:
	return _c + _front * float(a[0]) + _right * float(a[1]) + Vector3(0, float(a[2]), 0)


## Leaves' own shape: [the long way, half as wide, a bit hollow].
static var _leaf_mesh: ArrayMesh

static func _leaf() -> ArrayMesh:
	if _leaf_mesh:
		return _leaf_mesh
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := func(i: int) -> Array:
		var u := i / 8.0
		var w := 0.30 * pow(sin(PI * clampf(u * 0.94 + 0.03, 0.0, 1.0)), 0.8)
		var y := 0.16 * sin(PI * u) - 0.22 * u * u
		return [Vector3(-w, y + w * 0.22, -u), Vector3(0, y, -u), Vector3(w, y + w * 0.22, -u)]
	for i in 8:
		var a: Array = row.call(i)
		var b: Array = row.call(i + 1)
		for k in 2:
			for v in [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1]]:
				s.add_vertex(v)
	s.generate_normals()
	_leaf_mesh = s.commit()
	return _leaf_mesh


func _p(f: float, r: float) -> Vector3:
	return _ground(_c + _front * f + _right * r)


func _face(n: Node3D, to: Vector3) -> void:
	var d := to - n.global_position
	n.rotation.y = atan2(-d.x, -d.z)


func _hide_everybody() -> void:
	super._hide_everybody()
	var f = game.mission.get("flash")
	if is_instance_valid(f) and f.visible:
		f.visible = false
		_hid.append(f)


# ---------------------------------------------------------------- everything in it
func _build() -> void:
	_flash = Flash.build()
	_mama = Flash.build("mama")
	_baby = Flash.build("baby")
	_grandpa = Flash.build("grandpa")
	for q in [[_flash, 1.0], [_mama, 1.08], [_baby, 0.55], [_grandpa, 1.0]]:
		add_child(q[0])
		(q[0] as Node3D).scale = Vector3.ONE * float(q[1])
	_medal = _make_medal(0.8)
	_medal.visible = false
	var hook := _flash.find_child("Medal", true, false) as Node3D
	(hook if hook else _flash).add_child(_medal)
	for r: float in [0.85, -0.95]:
		var c := _cage()
		c[0].global_position = _p(0.0, r)
		c[0].rotation.y = atan2(-_front.x, -_front.z)
		_cages.append(c)
	var cloth := str(game.level_info.get("cloth", "desert"))
	for k in KITS:
		var man: Node3D = Soldiers.build(str(G.KIT[k]["body"]), 1, "medic:" + cloth if k == "medic" else cloth, 0)
		add_child(man)
		_men.append({"node": man, "st": {"speed": 0.0, "aim": 0.0, "slung": true, "weapon": "rifle", "kneel": false, "crouch": 0.0}, "kit": k, "to": Vector3.INF, "v": 0.0})
	_guard = Soldiers.build(str(G.KIT["e_rifle"]["body"]), 0, "scorn", 3)
	add_child(_guard)
	_guard.visible = false
	for q in _men:
		_layers(q["node"])
	_layers(_guard)


func _man(kit: String) -> Dictionary:
	for q in _men:
		if q["kit"] == kit:
			return q
	return _men[0]


func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _bit(on: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation = rot
	on.add_child(n)
	return n


func _block(on: Node3D, size: Vector3, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _bit(on, b, m, at, rot)


func _rod(on: Node3D, r0: float, r1: float, h: float, m: Material, at: Vector3, rot := Vector3.ZERO, sides := 8) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return _bit(on, c, m, at, rot)


## Wood below and above, iron bars between; the whole front (-Z) is the door. [the cage, its door]
func _cage() -> Array:
	var n := Node3D.new()
	add_child(n)
	var wood := _mat(Color(0.33, 0.24, 0.15))
	var dark := _mat(Color(0.24, 0.17, 0.11))
	var iron := _mat(Color(0.20, 0.21, 0.22), 0.5, 0.7)
	var w := 1.30
	var d := 1.10
	var h := 1.36
	_block(n, Vector3(w, 0.10, d), wood, Vector3(0, 0.05, 0))
	_block(n, Vector3(w + 0.06, 0.07, d + 0.06), wood, Vector3(0, h, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_block(n, Vector3(0.08, h, 0.08), dark, Vector3(sx * (w * 0.5 - 0.04), h * 0.5, sz * (d * 0.5 - 0.04)))
		for i in 7:
			_rod(n, 0.013, 0.013, h - 0.1, iron, Vector3(sx * (w * 0.5 - 0.04), h * 0.5, -d * 0.5 + 0.15 + i * (d - 0.3) / 6.0), Vector3.ZERO, 6)
	for i in 8:
		_rod(n, 0.013, 0.013, h - 0.1, iron, Vector3(-w * 0.5 + 0.16 + i * (w - 0.32) / 7.0, h * 0.5, d * 0.5 - 0.04), Vector3.ZERO, 6)
	var door := Node3D.new()
	n.add_child(door)
	door.position = Vector3(-w * 0.5 + 0.08, 0, -d * 0.5 + 0.04)
	var dw := w - 0.16
	for y: float in [0.16, h - 0.10]:
		_block(door, Vector3(dw, 0.06, 0.05), dark, Vector3(dw * 0.5, y, 0))
	for i in 8:
		_rod(door, 0.013, 0.013, h - 0.24, iron, Vector3(0.05 + i * (dw - 0.10) / 7.0, h * 0.5 + 0.03, 0), Vector3.ZERO, 6)
	_block(door, Vector3(0.11, 0.13, 0.06), _mat(Color(0.80, 0.62, 0.22), 0.35, 0.8), Vector3(dw - 0.05, h * 0.52, -0.05))          # the lock
	return [n, door]


## Tall trunks with a red cross on each: they were next. A place of its own, in the meadow.
func _build_grove() -> void:
	_grove = Node3D.new()
	add_child(_grove)
	var bark := _mat(Color(0.36, 0.28, 0.20), 0.95)
	var dark := _mat(Color(0.27, 0.205, 0.145), 1.0)
	var pale := _mat(Color(0.45, 0.365, 0.27), 1.0)
	var moss := _mat(Color(0.26, 0.36, 0.15), 0.95)
	var i := 0
	for q in [[-0.2, 0.55, 0.34], [-2.4, -1.9, 0.40], [-3.4, 2.7, 0.46], [-6.0, 0.4, 0.42], [-6.8, -3.9, 0.5]]:
		var p := _p(float(q[0]), float(q[1]))
		var r: float = q[2]
		var t := Node3D.new()
		_grove.add_child(t)
		t.global_position = p
		_face(t, _c + _front * 6.0)
		_rod(t, r * 1.12, r * 0.70, 26.0, bark, Vector3(0, 12.8, 0), Vector3.ZERO, 14)
		for k in 15:                            # the bark: ridges, lighter and darker
			var a := TAU * (k + 0.3 * sin(k * 2.7)) / 15.0
			var h := 5.0 + 3.0 * sin(k * 1.9)
			_block(t, Vector3(0.05 + 0.02 * sin(k * 3.1), h, 0.05), dark if k % 3 else pale, Vector3(sin(a) * r * 1.03, h * 0.5 + 0.8 * absf(sin(k * 5.3)), cos(a) * r * 1.03), Vector3(0, a, 0))
		_rod(t, r * 1.5, r * 1.08, 0.7, bark, Vector3(0, 0.25, 0), Vector3.ZERO, 12)
		for k in 5:                             # moss, low down on one side
			var a := 0.9 * k
			var s := SphereMesh.new()
			s.radius = 0.16
			s.height = 0.26
			_bit(t, s, moss, Vector3(sin(a) * r * 0.98, 0.25 + 0.16 * (k % 3), cos(a) * r * 0.98))
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.86, 0.09, 0.07)
		red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		red.roughness = 0.6
		var cross := Node3D.new()
		t.add_child(cross)
		cross.position = Vector3(0, 1.34, -r * 1.13)
		for a: float in [0.72, -0.72]:
			_block(cross, Vector3(0.085, 0.50, 0.02), red, Vector3(0, 0, 0), Vector3(0, 0, a))
		_crosses.append([cross, red])
		i += 1
	# and a little one, just planted
	var kid := Node3D.new()
	_grove.add_child(kid)
	kid.global_position = _p(1.15, -0.75)
	var heap := SphereMesh.new()
	heap.radius = 0.34
	heap.height = 0.22
	_bit(kid, heap, _mat(Color(0.27, 0.17, 0.10), 1.0), Vector3(0, 0.02, 0))
	_rod(kid, 0.016, 0.010, 0.62, _mat(Color(0.35, 0.42, 0.18)), Vector3(0, 0.38, 0), Vector3.ZERO, 6)
	_leaves_on(kid, Vector3(0, 0.66, 0), 7, 0.26, 0.10)


## Big leaves in a star round `at`.
func _leaves_on(on: Node3D, at: Vector3, n: int, long: float, wide: float) -> void:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.25, 0.55, 0.15)
	g.roughness = 0.7
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g2 := g.duplicate() as StandardMaterial3D
	g2.albedo_color = Color(0.36, 0.66, 0.20)
	for i in n:
		var a := TAU * i / n + 0.4 * sin(i * 2.1)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45 + 0.35 * sin(i * 1.7))
		var m := _bit(on, _leaf(), g if i % 2 else g2, at)
		m.basis = b * Basis.from_scale(Vector3(wide / 0.6, long, long))


## Their own branch: from beside the picture right through it, with leaves.
func _build_branch() -> void:
	_tree = Node3D.new()
	add_child(_tree)
	_tree.global_position = _p(0.0, 0.0) + Vector3(0, BRANCH, 0)
	_tree.rotation.y = atan2(-_front.x, -_front.z)          # its X runs across the picture, -Z comes towards us
	var bark := _mat(Color(0.37, 0.29, 0.20), 0.95)
	var dark := _mat(Color(0.28, 0.215, 0.15), 1.0)
	var moss := _mat(Color(0.28, 0.40, 0.16), 1.0)
	_rod(_tree, 0.115, 0.15, 7.6, bark, Vector3(0, -0.13, 0), Vector3(0, 0, PI * 0.5), 12)
	for i in 9:
		_block(_tree, Vector3(1.1 + 0.4 * sin(i * 2.2), 0.03, 0.05), dark, Vector3(-3.0 + i * 0.72, -0.13 + 0.115 * cos(i * 1.3), -0.115 * absf(sin(i * 1.3))))
		var s := SphereMesh.new()
		s.radius = 0.13
		s.height = 0.10
		_bit(_tree, s, moss, Vector3(-3.1 + i * 0.8, -0.03, 0.05 * sin(i * 2.0)))
	_rod(_tree, 0.55, 0.46, 16.0, bark, Vector3(-3.35, 2.0, 0.55), Vector3.ZERO, 16)
	for i in 12:
		var a := TAU * i / 12.0
		_block(_tree, Vector3(0.07, 6.0 + 3.0 * sin(i * 1.7), 0.05), dark, Vector3(-3.35 + sin(a) * 0.53, 1.2 + sin(i * 2.3), 0.55 + cos(a) * 0.53), Vector3(0, a, 0))
	for q in [[2.35, 0.5], [-2.35, 0.4], [3.1, 0.3], [0.55, 0.55], [-0.85, 0.5], [1.6, 0.6], [-1.75, 0.55]]:
		_rod(_tree, 0.03, 0.012, 1.1, bark, Vector3(float(q[0]), 0.42, float(q[1]) * 0.7), Vector3(0.45, 0, -0.25), 6)
		_leaves_on(_tree, Vector3(float(q[0]) + 0.13, 0.95, float(q[1]) * 1.15), 10, 0.62, 0.30)
		_leaves_on(_tree, Vector3(float(q[0]), 0.35, float(q[1]) * 0.6), 5, 0.42, 0.20)
	for q in [[-2.75, -0.30], [2.7, -0.26], [3.3, -0.2]]:          # and some that hang down in front
		_leaves_on(_tree, Vector3(float(q[0]), float(q[1]), -0.1), 6, 0.45, 0.20)


# ---------------------------------------------------------------- the pictures
func _next() -> void:
	_cut += 1
	_t = 0.0
	if _cut >= SHOTS.size():
		_end()
		return
	_who.text = ""
	_words.text = ""
	match _cut:
		0:
			_flash.global_position = _p(1.12, 0.85)
			_face(_flash, _cages[0][0].global_position)
			_mama.global_position = _cages[0][0].to_global(Vector3(-0.24, 0.10, 0.02))
			_baby.global_position = _cages[0][0].to_global(Vector3(0.27, 0.10, -0.24))
			_grandpa.global_position = _cages[1][0].to_global(Vector3(0, 0.10, 0.10))
			for n in [_mama, _baby, _grandpa]:
				_face(n, n.global_position + _front)
			_fst.merge({"reach": 1.0}, true)
			_bst["reach"] = 1.0
			var i := 0
			for q in _men:                         # they come in from both sides
				var side: float = [1.0, -1.0, 1.0, -1.0, 1.0][i]
				q["to"] = _p([1.9, 1.7, 0.9, 0.6, 2.5][i], side * [2.35, 2.1, 2.9, 2.7, 3.1][i])
				q["node"].global_position = _p([4.9, 4.4, 4.1, 3.6, 5.6][i], side * [4.4, 4.2, 4.6, 4.7, 5.2][i])
				i += 1
		2:
			_guard.visible = true
			_guard.global_position = _p(3.5, 0.1)
			_face(_guard, _cages[0][0].global_position + _right * -0.6)
			_flash.visible = false
			_puff(_flash.global_position)
			var i := 0
			for q in _men:                         # everybody turns round, in front of the cages
				q["node"].global_position = _p([0.95, 0.80, 0.55, 0.35, 0.75][i], [-0.35, 0.45, -1.95, 1.9, -1.15][i])
				q["to"] = Vector3.INF
				i += 1
		3:
			_flash.visible = true
			_guard.visible = false
			if _stars:
				_stars.visible = false
			_fst = {"speed": 0.0, "slap": _fst["slap"], "reach": 0.0}
			_flash.global_position = _p(1.72, 1.38)
			_face(_flash, _cages[0][0].global_position)
			var e := _man("engineer")
			e["node"].global_position = _p(0.92, 2.05)
			_face(e["node"], _p(0.55, 0.9))
			e["to"] = Vector3.INF
			for k in [["medic", 1.05, -0.85], ["heavy", 0.75, -2.0], ["sniper", 0.3, -2.7], ["rifleman", 0.2, 2.75]]:
				var q := _man(k[0])
				q["node"].global_position = _p(k[1], k[2])
				q["to"] = Vector3.INF
		4:
			for c in _cages:
				c[0].visible = false
			for n in [_flash, _mama, _baby, _grandpa]:
				n.visible = false
			var s = game.level.spots.get("goodbye", null)
			_settle(s if s is Vector3 else _c, [[[4.6, -0.8, 1.55], [0.0, 0.5, 1.0]], [[4.0, 0.1, 1.55], [1.1, -0.7, 0.5]], [[4.1, 0.5, 2.3], [0.0, 0.0, 3.0]], [[4.0, 0.0, 1.5], [-3.0, 2.5, 1.5]], [[4.0, 0.0, 1.5], [-2.4, -1.9, 1.5]]])
			_build_grove()
			for k in [["rifleman", 0.62, 0.72], ["medic", 1.55, -1.25], ["engineer", 1.05, -0.10], ["heavy", -1.75, -1.55], ["sniper", 0.6, 2.3]]:
				var q := _man(k[0])
				q["node"].global_position = _p(k[1], k[2])
			_face(_man("rifleman")["node"], _p(-0.2, 0.55))
			_face(_man("medic")["node"], _p(1.15, -0.75))
			_face(_man("engineer")["node"], _p(1.15, -0.75))
			_face(_man("heavy")["node"], _p(-2.4, -1.9))
			_face(_man("sniper")["node"], _p(-6.0, 1.5))
			_man("medic")["st"]["kneel"] = true
			_man("engineer")["st"]["kneel"] = true
		5:
			_grove.visible = false
			_build_branch()
			_medal.visible = true
			_fst = {"speed": 0.0, "slap": _fst["slap"], "sit": true}
			_mst = {"speed": 0.0, "sit": true}
			_bst = {"speed": 0.0, "sit": true}
			_gst = {"speed": 0.0, "sit": true, "eat": true}          # (his eyes are shut: he's asleep, and chewing in his dreams)
			var x := 0
			for n: Node3D in [_flash, _mama, _baby, _grandpa]:          # side by side on their branch, looking at you
				n.visible = true
				n.global_position = _tree.to_global(Vector3([0.62, -0.18, -0.70, -1.25][x], [-0.02, -0.02, 0.0, -0.02][x], -0.02))
				n.global_rotation.y = _tree.global_rotation.y + [-0.12, 0.05, 0.12, 0.25][x]
				x += 1
			for q in _men:
				q["st"]["kneel"] = false
				q["st"]["pet"] = 0.0


func _puff(p: Vector3) -> void:
	if game.fx == null:
		return
	for i in 12:
		game.fx._puff(p + Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 1.1), randf_range(-0.4, 0.4)), Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)),
			Color(0.32, 0.52, 0.18, 0.75), 0.12, 0.5, randf_range(0.5, 1.1), 0.3, 2.5, 0.0, 3.0)


func camera(dt: float) -> bool:
	if not _on:
		return false
	_t += dt
	var long: float = SHOTS[_cut]
	var k := clampf(_t / long, 0.0, 1.0)
	var fresh := _cut in [4, 5]                 # somewhere else: a blink of black in between
	_black.color.a = maxf(1.0 - smoothstep(0.0, 0.8, _t) if _cut == 0 else (1.0 - smoothstep(0.0, 0.35, _t) if fresh else 0.0), smoothstep(long - 1.0, long - 0.1, _t) if _cut == SHOTS.size() - 1 else (smoothstep(long - 0.3, long, _t) if _cut in [3, 4] else 0.0))
	_talk()
	_live(dt)
	var e := smoothstep(0.0, 1.0, k)
	var pos := Vector3.ZERO
	var to := Vector3.ZERO
	var fov := 44.0
	match _cut:
		0:                                     # two cages by the burnt-out bulldozers, and somebody small in front of them
			pos = _c + _front * lerpf(6.4, 4.5, e) + _right * lerpf(-2.4, -0.7, e) + Vector3(0, lerpf(2.3, 1.45, e), 0)
			to = _c + _front * 0.4 + _right * 0.15 + Vector3(0, 0.80, 0)
			fov = 50.0
		1:                                     # through the bars: his hand and hers
			pos = _c + _front * lerpf(2.55, 2.25, e) + _right * lerpf(-0.45, -0.25, e) + Vector3(0, 1.10, 0)
			to = _c + _front * 0.45 + _right * 0.78 + Vector3(0, 0.62, 0)
			fov = 44.0
		2:                                     # from the cages: him, and what comes up behind him
			var by := smoothstep(HIT + 0.5, HIT + 1.4, _t)
			pos = _c + _front * lerpf(2.1, 2.5, by) + _right * lerpf(3.4, 2.6, by) + Vector3(0, lerpf(1.35, 1.10, by), 0)
			to = _c + _front * lerpf(4.0, 4.65, by) + _right * 0.1 + Vector3(0, lerpf(1.12, 0.66, by), 0)
			fov = lerpf(56.0, 48.0, clampf(_t / HIT, 0.0, 1.0))
		3:                                     # the door opens
			pos = _c + _front * lerpf(4.1, 3.6, e) + _right * lerpf(0.5, 0.75, e) + Vector3(0, lerpf(1.45, 0.95, e), 0)
			to = _c + _front * 1.0 + _right * 0.92 + Vector3(0, lerpf(0.70, 0.46, e), 0)
			fov = lerpf(48.0, 44.0, e)
		4:                                     # the trees with the crosses: one is wiped off, one's planted. Then up into the leaves
			var up := smoothstep(5.0, 7.2, _t)
			pos = _c + _front * lerpf(4.6, 4.0, e) + _right * lerpf(-0.8, 0.1, e) + Vector3(0, 1.55, 0)
			to = _c + _front * -0.6 + _right * 0.1 + Vector3(0, 1.05 + 5.0 * up, -0.0)
			fov = 54.0
		5:                                     # home
			pos = _c + _front * lerpf(3.0, 3.7, e) + _right * lerpf(-0.5, 0.35, e) + Vector3(0, BRANCH + 0.10, 0)
			to = _c + _right * lerpf(-0.10, 0.22, e) + Vector3(0, BRANCH + 0.36, 0)
			fov = 46.0
	if _cut < 4:
		pos = _clear(to, pos)
	var j: float = game._shake * game._shake * 0.05
	game.cam.global_position = pos
	game.cam.look_at(to + Vector3(sin(_t * 47.0), cos(_t * 41.0), 0) * j, Vector3.UP)
	game.cam.fov = fov
	_fill.global_position = pos + Vector3(0, 0.9, 0) + _right * 0.8
	if _t >= long:
		_next()
	return true


func _talk() -> void:
	for i in LINES.size():
		var l: Array = LINES[i]
		if int(l[0]) != _cut or _t < float(l[1]) or _done.has(i):
			continue
		_done[i] = true
		var who: String = "Home Plate" if l[2] == "hq" else (_sign(str(l[2])) if str(l[2]) in KITS else str(l[2]))
		_who.text = who
		_words.text = str(l[3])
		if who != "":
			game.calls.to_me(who, str(l[3]), 5, "", 0.0)          # (with friends every computer plays it by itself)


func _once(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _live(dt: float) -> void:
	match _cut:
		0, 1:
			_bst["wave"] = _cut == 1 and _t > 2.4
			_mst["reach"] = 1.0 if _cut == 1 else 0.0
		2:
			_slap(dt)
		3:
			var open := smoothstep(0.5, 1.7, _t)
			_cages[0][1].rotation.y = 1.9 * open          # it swings out to the side
			if _t > 0.5 and _once("door"):
				game.bank.play("door/metal_open", _cages[0][0].global_position, 2.0)
			var out := smoothstep(1.7, 3.5, _t)
			_mst["reach"] = 1.0 if _t > 2.4 else 0.0
			_mst["speed"] = 0.5 if _t > 1.7 and _t < 3.4 else 0.0
			_mama.global_position = _cages[0][0].to_global(Vector3(-0.24, 0.10, 0.02)).lerp(_p(1.36, 0.62), out)
			_baby.global_position = _cages[0][0].to_global(Vector3(0.27, 0.10, -0.24)).lerp(_p(1.78, 0.86), smoothstep(2.2, 4.6, _t))
			_bst["speed"] = 0.45 if _t > 2.2 and _t < 4.5 else 0.0
			_bst["wave"] = _t > 4.6
			_bst["reach"] = 0.0
			_face(_mama, _flash.global_position)
			_face(_baby, _flash.global_position)
			_fst["reach"] = 1.0 if _t > 1.2 else 0.0
			_fst["eat"] = _t > 3.7                 # (his eyes go shut)
			_mst["eat"] = _t > 3.9
			_flash.global_position = _p(1.72, 1.38).lerp(_p(1.38, 1.16), smoothstep(2.4, 3.6, _t))
			_face(_flash, _mama.global_position)
			_gst["sit"] = true
		4:
			for i in _crosses.size():              # one is wiped off by hand; the others are gone because nobody means it any more
				var gone := smoothstep(1.0, 4.0, _t) if i == 0 else smoothstep(4.2, 5.4, _t)
				(_crosses[i][1] as StandardMaterial3D).albedo_color.a = 1.0 - gone
		5:
			_fst["wave"] = _t > 0.8
			_bst["wave"] = _t > 2.6
			_mst["wave"] = _t > 4.4
	if _cut in [0, 1, 2, 3, 5]:
		for q in [[_flash, _fst], [_mama, _mst], [_baby, _bst], [_grandpa, _gst]]:
			if (q[0] as Node3D).visible:
				Animals.animate(q[0], q[1], dt)
	for q in _men:
		var n: Node3D = q["node"]
		var st: Dictionary = q["st"]
		var to: Vector3 = q["to"]
		var v := 0.0
		if to != Vector3.INF and _cut < 2:         # walking in
			var d := to - n.global_position
			d.y = 0.0
			if d.length() > 0.15:
				v = minf(1.7, d.length() * 2.2 + 0.2)
				var p := n.global_position + d.normalized() * v * dt
				n.global_position = p.lerp(_ground(p), minf(1.0, dt * 12.0)) if absf(_ground(p).y - p.y) < 0.6 else p
				_face(n, to)
			else:
				_face(n, _c + _right * 0.4)
		q["v"] = move_toward(float(q["v"]), v, dt * 5.0)
		st["speed"] = float(q["v"])
		st["move"] = Vector2(0, 1)
		match _cut:
			0, 1:
				st["look_at"] = n.to_local(_flash.global_position + Vector3(0, 0.6, 0))
			2:
				_face(n, _guard.global_position) if _once("turn%s" % q["kit"]) else null
				st["look_at"] = n.to_local(_guard.global_position + Vector3(0, 1.5, 0))
			3:
				_face(n, _p(1.3, 0.8)) if _t < 0.05 and q["kit"] != "engineer" else null
				st["pet"] = 1.0 if q["kit"] == "engineer" and _t < 1.3 else 0.0
				st["pet_at"] = n.to_local(_cages[0][1].to_global(Vector3(1.05, 0.75, -0.05)))
				st["look_at"] = n.to_local(_p(1.3, 0.85) + Vector3(0, 0.7, 0))
				st["kneel"] = q["kit"] == "medic"
				st["wave"] = false
			4:
				var at := _p(1.15, -0.75) + Vector3(0, 0.45, 0)
				if q["kit"] == "rifleman":         # he rubs it off
					var c: Node3D = _crosses[0][0]
					at = c.to_global(Vector3(0.14 * sin(_t * 7.0), 0.13 * cos(_t * 4.6), -0.02))
					st["pet"] = 1.0 if _t < 4.6 else 0.0
				elif q["kit"] in ["medic", "engineer"]:
					st["pet"] = 1.0
					at += Vector3(0, -0.22 + 0.05 * sin(_t * 5.0), 0)
				st["pet_at"] = n.to_local(at)
				st["look_at"] = n.to_local(at if q["kit"] != "sniper" and q["kit"] != "heavy" else _c + _front * -4.0 + Vector3(0, 6.0, 0))
				st["salute"] = q["kit"] == "heavy" and _t > 1.0 and _t < 4.0
		n.visible = _cut < 5
		if n.visible:
			Soldiers.animate(n, st, dt)


## The last guard, and who's behind him.
func _slap(dt: float) -> void:
	if _t > 0.95 and not _flash.visible:           # suddenly somebody's there
		_flash.visible = true
		_flash.global_position = _p(4.72, 0.1)
		_face(_flash, _guard.global_position)
		_fst = {"speed": 0.0, "slap": _fst["slap"], "reach": 0.0, "sneak": true}
		_puff(_flash.global_position)
	if _t > HIT - 1.82 and _once("up"):
		_fst["slap"] = int(_fst["slap"]) + 1
		_fst["sneak"] = false
		game.bank.play("sloth/up", _flash.global_position, 8.0)
	if _t > HIT and _once("slap"):
		game.bank.play("sloth/slap", _flash.global_position, 16.0)
		game.shake(game.cam.global_position, 7.0)
		_guard_v = (_flash.global_basis.x * -1.0 - _flash.global_basis.z * 0.25).normalized() * 7.5 + Vector3(0, 4.6, 0)
		_guard_st.merge({"flying": true, "dead": true, "aim": 0.0, "gentle": not Settings.blood}, true)
		_stars = Node3D.new()
		add_child(_stars)
		for i in 5:
			_bit(_stars, Sloth._star(), null, Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.32)
		game.bank.play("sloth/stars", _guard.global_position, 2.0)
	if _done.has("slap"):
		var p := _guard.global_position + _guard_v * dt
		_guard_v.y -= 9.8 * dt
		var g := _ground(p)
		if p.y <= g.y:
			p.y = g.y
			_guard_v = _guard_v.lerp(Vector3.ZERO, minf(1.0, dt * 7.0))
			_guard_v.y = 0.0
			_guard_st["flying"] = false
		_guard.global_position = p
		_stars.global_position = p + Vector3(0, 1.85 if _guard_st["flying"] else (1.12 if not Settings.blood else 0.5), 0)
		_stars.rotation.y += dt * 4.5
	Soldiers.animate(_guard, _guard_st, dt)


## Whatever goes wrong, nobody waits here for ever.
func _process(dt: float) -> void:
	if not _on:
		return
	_all_t += dt
	var limit := 8.0
	for c in SHOTS:
		limit += float(c)
	if _all_t > limit:
		print("LINE the rescue took too long and was ended")
		_end()
