extends "res://scripts/line/farewell.gd"
## The flight home, the very last scene of the story (the owner, 2027-01-01: the air support "also bombs the whole compound, on the helicopter the
## team" has its fun "with Scorn, saying something like: look, we fixed your base now, looks much better, how do you like that"). Everybody is off
## the island. The helicopter goes round it once more, Scorn sits on the bench between the gunner and the engineer, and behind them, through
## the open door, his fortress comes down. And then (the owner, 2027-01-02, after playing that): "Magnus Scorn says, oh no, my rare cards, Flash slaps
## him and calls him a child, then the volcano erupts anyways and takes everything out. The team calls him stupid for building a base in such an absurd
## location, the team jokes about wasting the air strike when the whole thing was going to blow anyways." (volcano.gd) About 105 s; Space skips it.
##   play(game, "", "")   -> signal finished          camera(dt) -> true while it runs (as the goodbyes, farewell.gd)
## The people sit in a cabin of their own, built here: its bench runs along x, they look towards -z (the camera), the open door is behind them (+z).

const Strike := preload("res://scripts/line/airstrike.gd")
const Models := preload("res://scripts/battle/models.gd")
const Effects := preload("res://scripts/battle/effects.gd")
const Volcano := preload("res://scripts/line/volcano.gd")
const Sloth := preload("res://scripts/line/sloth.gd")
enum {OFF_PAD, COMFY, JETS, TURNS, KEEP, BETTER, CARDS, SLAP, CHILD, BOOM, ERUPTS, LAVA, JOKES, AWAY}
const SHOTS := [4.6, 6.6, 7.6, 6.2, 7.6, 9.8, 6.3, 6.3, 5.6, 4.6, 8.8, 7.2, 18.8, 8.8]
## [picture, second, who, what]
const LINES := [[OFF_PAD, 0.3, "hq", "The island is empty. Everybody's on the boats, animals first."], [OFF_PAD, 3.0, "The harbour", "Then look out of the window. This one's on us."],
	[COMFY, 0.4, "heavy", "Comfy, Magnus? You'll want to see this."], [COMFY, 3.9, "Scorn", "See what?"],
	[TURNS, 0.2, "Scorn", "My fortress! My beautiful FORTRESS!"], [TURNS, 3.2, "heavy", "Look! We fixed your base for you!"],
	[BETTER, 0.3, "engineer", "Looks much better now. Open plan. Lots of fresh air."], [BETTER, 3.9, "medic", "How do you like it, Mr. Scorn?"], [BETTER, 6.0, "Scorn", "I hate you. I hate ALL of you."], [BETTER, 8.1, "sniper", "He loves it."],
	[CARDS, 0.4, "Scorn", "Wait. Oh no. Oh NO! My CARDS!"], [CARDS, 3.3, "Scorn", "My rare monster cards were in there!"],
	[SLAP, 0.2, "engineer", "Your... trading cards?"], [SLAP, 2.0, "Scorn", "The shiny dragon! There are only THREE in the whole..."], [CHILD, 0.5, "Flash", "You... are... a... child."], [CHILD, 3.9, "heavy", "Flash can TALK?!"],
	[BOOM, 2.0, "medic", "What was THAT?!"],
	[ERUPTS, 0.8, "Scorn", "Oh, that? That's just the volcano."], [ERUPTS, 4.0, "sniper", "JUST the volcano?! It's taking the whole island!"],
	[LAVA, 0.5, "engineer", "The lava's getting everything. Every last bit of it."], [LAVA, 4.2, "medic", "Good thing nobody's home."],
	[JOKES, 0.3, "heavy", "You built your base on a VOLCANO?!"], [JOKES, 3.1, "Scorn", "The heating was free!"], [JOKES, 5.2, "sniper", "Magnus, that is the most STUPID place for a base I have ever seen."],
	[JOKES, 10.0, "engineer", "So we wasted a whole air strike. It was all going to blow up anyway!"], [JOKES, 15.1, "medic", "Nobody should have been living there in the first place."],
	[AWAY, 0.5, "hq", "Home Plate to all call signs. The island is gone. Thank you. Go home."], [AWAY, 5.9, "heavy", "You're welcome, Magnus."]]
## The FAMILY version says it like this.
const SOFTER := {"I hate you. I hate ALL of you.": "You are all TERRIBLE decorators!", "Magnus, that is the most STUPID place for a base I have ever seen.": "Magnus, that is the SILLIEST place for a base I have ever seen."}
## Where the eruption is when a picture begins (as in any film, the pictures overlap a little).
const SINCE := {ERUPTS: 1.0, LAVA: 4.6, JOKES: 15.0, AWAY: 30.0}
const SWINGS := 2.6                      # Flash lifts his arm
const HITS := SWINGS + 1.82              # and there it lands
const GOES := 0.5                        # the volcano, in its picture
## The jets: [second they start, from, to (metres on the plan: east, north), bombs]. The first bomb lands 3.4 s later.
const RUNS := [[8.9, 84, 44, 236, 44, 12], [10.5, 236, 66, 90, 64, 12], [12.3, 84, 84, 236, 86, 12], [16.0, 236, 104, 90, 104, 11], [18.4, 90, 112, 236, 108, 11], [21.6, 102, 131, 214, 136, 10], [23.2, 182, 184, 128, 184, 4], [29.4, 100, 70, 230, 110, 9], [32.6, 220, 190, 110, 150, 9]]
## What they do in every picture: who -> pose, and the seconds to get there.
const DOES := {
	COMFY: {"heavy": "bench_round_l", "scorn": "bench_tied", "engineer": "bench", "sniper": "bench"},
	TURNS: {"heavy": "bench_thumb", "scorn": "bench_back", "engineer": "bench_laugh", "sniper": "bench"},
	BETTER: {"heavy": "bench_laugh", "scorn": "bench_sunk", "engineer": "bench_round_r", "sniper": "bench"},
	CARDS: {"heavy": "bench", "scorn": "bench_sunk", "engineer": "bench_laugh", "sniper": "bench"},
	SLAP: {"heavy": "bench", "scorn": "bench_tied", "engineer": "bench", "sniper": "bench"},
	CHILD: {"heavy": "bench", "scorn": "bench_dizzy", "engineer": "bench", "sniper": "bench"},
	BOOM: {"heavy": "bench_laugh", "scorn": "bench_tied", "engineer": "bench_laugh", "sniper": "bench_laugh"},
	JOKES: {"heavy": "bench_thumb", "scorn": "bench_tied", "engineer": "bench", "sniper": "bench"}}
## And what they do later in it: [picture, second, who, pose, seconds to get there].
const THEN := [[COMFY, 4.6, "scorn", "bench_back", 0.7], [TURNS, 4.4, "scorn", "bench_sunk", 1.1], [TURNS, 4.4, "heavy", "bench_round_l", 0.6], [BETTER, 5.9, "scorn", "bench_tied", 0.4], [BETTER, 5.9, "engineer", "bench_laugh", 0.5],
	[CARDS, 0.35, "scorn", "bench_tied", 0.25], [CARDS, 1.6, "engineer", "bench_round_r", 0.5], [CARDS, 2.4, "scorn", "bench_back", 0.5], [CARDS, 4.9, "scorn", "bench_sunk", 0.9],
	[SLAP, HITS, "scorn", "bench_slapped", 0.09], [SLAP, HITS + 1.3, "scorn", "bench_dizzy", 0.8], [SLAP, HITS + 0.5, "heavy", "bench_laugh", 0.4], [SLAP, HITS + 0.7, "engineer", "bench_laugh", 0.4], [SLAP, HITS + 0.9, "sniper", "bench_laugh", 0.5],
	[BOOM, GOES + 0.45, "engineer", "bench_look_r", 0.45], [BOOM, GOES + 0.55, "heavy", "bench_look_l", 0.5], [BOOM, GOES + 0.7, "scorn", "bench_back", 0.6], [BOOM, GOES + 0.8, "sniper", "bench_look_l", 0.5],
	[JOKES, 1.0, "heavy", "bench_round_l", 0.5], [JOKES, 5.4, "scorn", "bench_sunk", 1.0], [JOKES, 9.0, "heavy", "bench_laugh", 0.5], [JOKES, 9.9, "engineer", "bench_thumb", 0.5], [JOKES, 13.4, "engineer", "bench_laugh", 0.5], [JOKES, 13.8, "sniper", "bench_laugh", 0.5]]
const SEATS := {"heavy": 0.58, "scorn": 0.0, "engineer": -0.58, "sniper": 1.24}          # along the bench (the camera sees +x on its left)
const DOOR := 0.78                       # where the open door is
const WIDE := 2.1                        # half the cabin
const BOX := -0.30                       # the box Flash sits on

var _clock := 0.0                        # since it began
var _cabin: Node3D
var _crew := {}                          # kit -> {node, st}
var _boss: Node3D
var _boss_st := {"pose": "bench_tied", "pose_secs": 0.0}
var _bird_node: Node3D
var _told := {}
var _ran := 0
var _flash := 0.0
var _glow: OmniLight3D
var _lamp: OmniLight3D
var _snd: AudioStreamPlayer
var _all := 0.0
var _mid := Vector3.ZERO                 # the middle of the fortress
var _was_done := false
var _bang_t := 30.0
var _smoke: Node3D
var _all_down := false
var _volcano: Node3D
var _sloth: Node3D                       # Flash came along. He sits on the box, until somebody needs a slap
var _sloth_st := {"speed": 0.0, "slap": 0, "sit": true}
var _stars: Node3D
var _did := {}


func play(g: Node, _what: String, _nm: String) -> void:
	game = g
	_w = {"size": 1.0}
	_mid = _plan(160, 120, 34.0)
	_hide_everybody()
	_screen()
	_was_fov = g.cam.fov
	_was_done = g.mission.done
	g.mission.done = true                      # (the game's own display is off then)
	if g.level.has_method("get_ruins_ready"):
		g.level.get_ruins_ready()
	if g.fx and DisplayServer.get_name() != "headless":          # the bombs fill the game's own pools of smoke: what burns has others
		_smoke = Effects.new()
		_smoke.max_wrecks = 30
		_smoke.flames = 0.55
		_smoke.flames_heat = 0.66
		g.add_child(_smoke)
		_smoke.biome = g.fx.biome
		_smoke.wind = g.fx.wind
		g.level.ruin_fx = _smoke
	_volcano = Volcano.new()
	add_child(_volcano)
	_volcano.setup(g)
	g.bank._sets.merge((load("res://scripts/line/sloth_sounds.gd") as GDScript).all(), true)
	_build()
	_on = true
	_next()


## A place on the plan (metres east, metres north), so high over the sea.
func _plan(x: float, y: float, h: float) -> Vector3:
	var p: Vector3 = game.mission._pt([x, y])
	return Vector3(p.x, h, p.z)


func _hide_everybody() -> void:
	super._hide_everybody()
	var m: Node = game.mission
	for f in m.get("_friends"):
		if is_instance_valid(f["node"]) and f["node"].visible:
			f["node"].visible = false
			_hid.append(f["node"])
	for n in [m.get("_scorn"), m.get("_horde"), m.get("_bird")]:
		if n != null and is_instance_valid(n) and n.visible:
			n.visible = false
			_hid.append(n)


# ================================================================= the cabin and who's in it
func _build() -> void:
	_cabin = Node3D.new()
	add_child(_cabin)
	if DisplayServer.get_name() != "headless":
		_walls()
	var cloth := str(game.level_info.get("cloth", "desert"))
	for k in KITS:
		var n: Node3D = Soldiers.build(str(G.KIT[k]["body"]), 1, "medic:" + cloth if k == "medic" else cloth, 0)
		_cabin.add_child(n)
		var st := {"speed": 0.0, "aim": 0.0, "slung": true, "weapon": "rifle"}
		if SEATS.has(k):
			n.position = Vector3(SEATS[k], 0, 0.20)
			st = {"pose": "bench", "pose_secs": 0.0}
		elif k == "medic":                       # on one knee in front of him, half turned away from the camera
			n.position = Vector3(-1.16, 0, -0.10)
			n.rotation.y = -1.9
			st["kneel"] = true
		else:                                    # you: in the doorway, a hand on the strap
			n.position = Vector3(-1.66, 0, 0.42)
			n.rotation.y = 2.5
			st["grab_r"] = Vector3(0.30, 1.86, -0.10)
		_crew[k] = {"node": n, "st": st}
		_layers(n)
		for i in 12 + 17 * _crew.size():           # (nobody breathes in step)
			Soldiers.animate(n, st, 1.0 / 20.0)
	_boss = Soldiers.build_soldier("assault", 0, "scorn_boss")
	_cabin.add_child(_boss)
	_boss.position = Vector3(SEATS["scorn"], 0, 0.20)
	_layers(_boss)
	Soldiers.animate(_boss, _boss_st, 0.1)
	_sloth = Animals.build("flash", 0)
	_cabin.add_child(_sloth)
	_layers(_sloth)
	_stars = Node3D.new()
	_cabin.add_child(_stars)
	_stars.visible = false
	for i in 5:
		var s := MeshInstance3D.new()
		s.mesh = Sloth._star()
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stars.add_child(s)
		s.position = Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.27
	_bird_node = Models.build_vehicle("scout_heli", 1, "desert")
	add_child(_bird_node)
	_fill = OmniLight3D.new()
	_fill.light_color = Color(1.0, 0.90, 0.78)
	_fill.omni_range = 5.5
	_fill.omni_attenuation = 0.8
	_fill.light_energy = 0.85
	_fill.light_specular = 0.25
	add_child(_fill)
	_lamp = OmniLight3D.new()                    # the red lamp under the roof
	_lamp.light_color = Color(1.0, 0.42, 0.26)
	_lamp.omni_range = 3.6
	_lamp.light_energy = 0.5
	_cabin.add_child(_lamp)
	_lamp.position = Vector3(1.2, 2.05, -0.4)
	_glow = OmniLight3D.new()                    # what falls in through the door when the bombs go off
	_glow.light_color = Color(1.0, 0.66, 0.30)
	_glow.omni_range = 9.0
	_glow.light_energy = 0.0
	_cabin.add_child(_glow)
	_glow.position = Vector3(0, 1.3, 3.2)
	_snd = AudioStreamPlayer.new()
	var a: Array = game.bank._sets.get("loop/helicopter", [])
	if not a.is_empty():
		_snd.stream = a[0]
		_snd.volume_db = -15.0
		add_child(_snd)
		_snd.play()


func _mat(c: Color, metal := 0.35, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


func _bx(at: Vector3, size: Vector3, m: Material, turn := Vector3.ZERO) -> void:
	var q := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	q.mesh = b
	q.material_override = m
	_cabin.add_child(q)
	q.position = at
	q.rotation = turn


func _walls() -> void:
	var skin := _mat(Color(0.24, 0.27, 0.22))
	var dark := _mat(Color(0.10, 0.11, 0.10), 0.5, 0.5)
	var floor_ := _mat(Color(0.16, 0.16, 0.15), 0.4, 0.7)
	var red := _mat(Color(0.46, 0.09, 0.06), 0.0, 0.95)
	var pad := _mat(Color(0.30, 0.31, 0.26), 0.0, 0.95)
	_bx(Vector3(0, -0.05, -0.8), Vector3(WIDE * 2.0, 0.10, 3.3), floor_)
	for i in 8:                                  # the floor's ribs
		_bx(Vector3(-WIDE + 0.3 + i * 0.52, 0.004, -0.8), Vector3(0.05, 0.02, 3.2), dark)
	_bx(Vector3(0, 2.33, -0.8), Vector3(WIDE * 2.0, 0.10, 3.3), skin)
	for s: float in [-1.0, 1.0]:                 # the ends, and the wall on both sides of the door
		_bx(Vector3(s * (WIDE + 0.04), 1.15, -0.8), Vector3(0.10, 2.4, 3.3), skin)
		_bx(Vector3(s * (WIDE - 0.10), 1.15, DOOR), Vector3(0.24, 2.4, 0.12), skin)
		_bx(Vector3(s * (WIDE - 0.22), 1.15, DOOR - 0.03), Vector3(0.05, 2.3, 0.16), dark)
		for z: float in [-1.6, -0.8, 0.0]:
			_bx(Vector3(s * (WIDE - 0.03), 1.15, z), Vector3(0.08, 2.3, 0.07), dark)
		_bx(Vector3(s * (WIDE - 0.06), 1.35, -0.42), Vector3(0.05, 0.55, 0.62), pad)
	_bx(Vector3(0, 2.22, DOOR), Vector3(WIDE * 2.0, 0.16, 0.14), dark)          # over the door, and its rail
	_bx(Vector3(0, 0.02, DOOR), Vector3(WIDE * 2.0, 0.07, 0.14), dark)
	for z: float in [-1.5, -0.7, 0.1]:             # ribs under the roof
		_bx(Vector3(0, 2.25, z), Vector3(WIDE * 2.0, 0.07, 0.07), dark)
	_bx(Vector3(0.36, 0.44, 0.20), Vector3(2.9, 0.045, 0.44), red)               # the bench: red webbing on a frame
	_bx(Vector3(0.36, 0.43, -0.03), Vector3(2.95, 0.035, 0.035), dark)
	_bx(Vector3(0.36, 0.43, 0.43), Vector3(2.95, 0.035, 0.035), dark)
	_bx(Vector3(0.36, 1.02, 0.47), Vector3(2.95, 0.030, 0.030), dark)
	for i in 9:
		_bx(Vector3(-1.02 + i * 0.345, 0.73, 0.465), Vector3(0.05, 0.58, 0.012), red)
	for x: float in [-1.08, 0.36, 1.80]:
		_bx(Vector3(x, 0.22, 0.02), Vector3(0.035, 0.44, 0.035), dark)
		_bx(Vector3(x, 0.52, 0.46), Vector3(0.035, 1.02, 0.035), dark)
	for x: float in [-1.7, -0.6, 0.6, 1.5]:        # straps from the roof
		_bx(Vector3(x, 2.07, -0.28), Vector3(0.03, 0.30, 0.008), pad)
		_bx(Vector3(x, 1.91, -0.28), Vector3(0.11, 0.025, 0.02), dark)
	_bx(Vector3(0, 1.15, -2.52), Vector3(WIDE * 2.0, 2.5, 0.10), skin)              # the front end, behind the camera: only Flash's own picture shows it
	for x: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
		_bx(Vector3(x, 1.15, -2.45), Vector3(0.06, 2.4, 0.05), dark)
	_bx(Vector3(-0.40, 1.30, -2.42), Vector3(0.44, 0.34, 0.12), _mat(Color(0.72, 0.70, 0.64), 0.0, 0.8))          # first aid
	for q in [Vector3(0.20, 0.06, 0.01), Vector3(0.06, 0.20, 0.01)]:
		_bx(Vector3(-0.40, 1.30, -2.355), q, _mat(Color(0.10, 0.42, 0.18), 0.0, 0.8))
	_bx(Vector3(0.45, 1.05, -2.42), Vector3(0.55, 0.80, 0.10), pad)
	_bx(Vector3(0.93, 0.19, BOX), Vector3(0.32, 0.36, 0.36), _mat(Color(0.20, 0.25, 0.15), 0.1, 0.8))          # a box somebody forgot


# ================================================================= the pictures
func _next() -> void:
	_cut += 1
	_t = 0.0
	if _cut >= SHOTS.size():
		_end()
		return
	_who.text = ""
	_words.text = ""
	var inside: bool = DOES.has(_cut)
	_cabin.visible = inside
	_fill.visible = inside
	_bird_node.visible = _cut in [OFF_PAD, ERUPTS, AWAY]
	if inside:
		for k: String in DOES[_cut]:
			var st: Dictionary = _boss_st if k == "scorn" else _crew[k]["st"]
			st["pose"] = DOES[_cut][k]
			st["pose_secs"] = 0.0
	# nobody ever sees Flash move: he's simply somewhere else in the next picture
	var down := _cut in [SLAP, CHILD, BOOM]
	_sloth_st = {"speed": 0.0, "slap": _sloth_st["slap"], "sit": not down, "wave": _cut in [COMFY, BETTER, JOKES]}
	_sloth.position = Vector3(0.04, 0.0, -1.04) if down else Vector3(0.93, 0.37, BOX)
	_sloth.rotation.y = PI if down else 0.12
	for i in 30 if inside and not _cut in [CHILD, BOOM] else 0:          # (he sits there already when we look)
		Animals.animate(_sloth, _sloth_st, 0.05)
	if _cut == BOOM and _smoke:                  # after half a minute of burning you'd see nothing but smoke in the door, and the mountain is what this is about
		_smoke.visible = false
	_stars.visible = false
	if _cut == ERUPTS and game.level.get("far_"):          # the boats have got well away
		for b: Array in game.level.far_._boats:
			var h: Transform3D = b[1]
			b[1] = Transform3D(h.basis, h.origin + ((h.origin - _mid) * Vector3(1, 0, 1)).normalized() * 190.0)
	if SINCE.has(_cut):
		if _volcano.t < 0.0:
			_volcano.erupt()
		_volcano.t = float(SINCE[_cut])
	if _snd:
		_snd.volume_db = -13.0 if inside else -22.0


## Where the helicopter is: once round in front of the island, then out towards the sun.
func _flight(t: float) -> Vector3:
	if t < float(SHOTS[0]):
		var k := t / float(SHOTS[0])
		return _plan(168.0 + 26.0 * k * k, 196.0 - 60.0 * k * k, 53.0 + 16.0 * k)
	var k := clampf((t - float(SHOTS[0])) / 36.0, 0.0, 1.0)
	var on := maxf(0.0, t - float(SHOTS[0]) - 36.0)          # and slowly back again: from there the mountain is right behind the fortress
	return _plan(lerpf(118.0, 206.0, k) - 0.35 * on, -52.0 - 10.0 * sin(k * PI) - 0.25 * on, 24.0 + 2.0 * sin(t * 0.5))


func camera(dt: float) -> bool:
	if not _on:
		return false
	_t += dt
	_clock += dt
	var long: float = SHOTS[_cut]
	var k := clampf(_t / long, 0.0, 1.0)
	var last := _cut == SHOTS.size() - 1
	_black.color.a = maxf(1.0 - smoothstep(0.0, 0.8, _t) if _cut == 0 else 0.0, smoothstep(long - 1.6, long - 0.1, _t) if last else 0.0)
	_talk()
	_live(dt)
	var pos := Vector3.ZERO
	var to := Vector3.ZERO
	var fov := 44.0
	var up := Vector3.UP
	match _cut:
		OFF_PAD:
			pos = _plan(150, 206, 50.0)
			to = _bird_node.global_position
			fov = lerpf(52.0, 40.0, k)
		JETS:                                  # from the sea: all of it, and they come
			pos = _plan(lerpf(146, 152, k), -74, 19.0)
			to = _plan(163, 120, 38.0)
			fov = lerpf(56.0, 50.0, k)
		KEEP:
			pos = _plan(lerpf(206, 200, k), 66, 66.0)
			to = _plan(160, 176, 40.0)
			fov = lerpf(44.0, 39.0, k)
		ERUPTS:                                # the whole mountain, and how small we are
			var back_ := smoothstep(0.10, 0.50, k)             # first the crater, then all of it
			pos = _plan(lerpf(190, 182, k), -128, 21.0)
			to = _plan(lerpf(66.0, 112.0, back_), lerpf(640.0, 330.0, back_), lerpf(262.0, 142.0, back_))
			fov = lerpf(25.0, 57.0, back_)
		LAVA:                                  # down over what the jets had left
			pos = _plan(lerpf(219, 211, k), lerpf(84, 78, k), lerpf(64.0, 71.0, k))
			to = _plan(154, 190, 38.0)
			fov = lerpf(50.0, 46.0, k)
		AWAY:                                  # what's left of it: nothing. And off into the sun
			pos = _plan(lerpf(60, 52, k), -150, 30.0)
			to = _plan(lerpf(150, 196, k), lerpf(170, 90, k), lerpf(84.0, 62.0, k))
			fov = 60.0
		SLAP:                                  # from the side: his arm comes from over there
			var a := Vector3(1.02, 1.30, -1.86).lerp(Vector3(0.94, 1.26, -1.74), k)
			pos = _cabin.to_global(a + Vector3(0.006 * sin(_clock * 31.0), 0.008 * sin(_clock * 27.0), 0))
			to = _cabin.to_global(Vector3(-0.14, 1.02, -0.18))
			up = _cabin.global_basis.y
			fov = 60.0
			_fill.global_position = _cabin.to_global(Vector3(0.7, 1.9, -1.5))
		CHILD:                                 # over Scorn's shoulder
			pos = _cabin.to_global(Vector3(0.36, 1.30, 0.40).lerp(Vector3(0.35, 1.24, 0.30), k) + Vector3(0.005 * sin(_clock * 31.0), 0.006 * sin(_clock * 27.0), 0))
			to = _cabin.to_global(Vector3(0.02, 0.73, -1.04))
			up = _cabin.global_basis.y
			fov = lerpf(46.0, 36.0, k)
			_fill.global_position = _cabin.to_global(Vector3(0.5, 1.5, 0.1))
		BOOM:                                  # low down: over their heads you see the mountain
			pos = _cabin.to_global(Vector3(lerpf(0.16, 0.22, k), 0.98, -2.10) + Vector3(0.006 * sin(_clock * 31.0), 0.008 * sin(_clock * 27.0), 0))
			to = _cabin.to_global(Vector3(0.02, 1.50, 0.4))
			up = _cabin.global_basis.y
			fov = 58.0
			_fill.global_position = _cabin.to_global(Vector3(0.6, 1.6, -1.6))
		_:                                     # in the cabin
			var x: float = {COMFY: lerpf(0.42, 0.24, k), TURNS: lerpf(-0.10, 0.10, k), BETTER: lerpf(0.52, 0.10, k), CARDS: lerpf(0.10, 0.02, k), JOKES: lerpf(0.34, 0.06, k)}[_cut]
			var c := Vector3(x, 1.40, {COMFY: -2.05, TURNS: -1.78, BETTER: -1.95, CARDS: -1.62, JOKES: -2.0}[_cut] + 0.12 * k)
			pos = _cabin.to_global(c + Vector3(0.006 * sin(_clock * 31.0), 0.008 * sin(_clock * 27.0), 0))
			to = _cabin.to_global(Vector3({COMFY: 0.16}.get(_cut, 0.06), 1.27, 0.4))
			up = _cabin.global_basis.y
			fov = 56.0
			_fill.global_position = _cabin.to_global(Vector3(x + 0.5, 1.7, -1.6))
	var shake: float = game._shake * game._shake
	game.cam.global_position = pos + Vector3(sin(_clock * 43.0), cos(_clock * 37.0), 0) * 0.05 * shake
	game.cam.look_at(to, up)
	game.cam.fov = fov
	if _t >= long:
		_next()
	return true


func _talk() -> void:
	for i in LINES.size():
		var l: Array = LINES[i]
		if int(l[0]) != _cut or _t < float(l[1]) or _told.has(i):
			continue
		_told[i] = true
		var who: String = str(l[2])
		who = "Home Plate" if who == "hq" else who if who in ["Scorn", "The harbour", "Flash"] else _sign(who)
		_who.text = who
		var what: String = str(SOFTER.get(l[3], l[3])) if not Settings.blood else str(l[3])
		_words.text = what
		game.calls.to_me(who, what, 5, "", 0.0)          # (every computer plays its own)


func _live(dt: float) -> void:
	# ---- where the helicopter is
	var p := _flight(_clock)
	if _cut == AWAY:                             # off it goes
		p = _plan(82.0 + _t * 13.0, -92.0 - _t * 1.5, 33.0 + _t * 1.3)
	var ahead := (_flight(_clock + 0.2) if _cut != AWAY else p + _plan(13, -1.5, 1.3) - _plan(0, 0, 0)) - p
	_bird_node.global_position = p
	if ahead.length() > 0.01:
		_bird_node.rotation = Vector3(-0.12, atan2(-ahead.x, -ahead.z), 0.05 * sin(_clock * 0.9))
	Models.animate_vehicle(_bird_node, {"speed": 20.0, "throttle": 1.0, "rotor": 1.0}, dt)
	# the cabin hangs in the air with its door towards the island, leaning that way: then you see over their heads what happens there
	var back := (_mid - p) * Vector3(1, 0, 1)
	back = back.normalized()
	var side := Vector3.UP.cross(back)
	_cabin.global_transform = Transform3D(Basis(side, Vector3.UP, back), p) * Transform3D(Basis.from_euler(Vector3({BOOM: 0.015, JOKES: 0.075}.get(_cut, 0.20) + 0.010 * sin(_clock * 1.1), 0.0, 0.018 * sin(_clock * 0.8))), Vector3.ZERO)
	# ---- the people
	if _cabin.visible:
		for q in _crew:
			var st: Dictionary = _crew[q]["st"]
			var n: Node3D = _crew[q]["node"]
			if not st.has("pose"):
				st["look_at"] = n.to_local(_boss.global_position + Vector3(0, 1.25, 0)) if q == "medic" and _cut != BOOM or _cut not in [TURNS, BOOM] else n.to_local(_mid)
			Soldiers.animate(n, st, dt)
		for i in THEN.size():
			var e: Array = THEN[i]
			if int(e[0]) == _cut and _t >= float(e[1]) and not _did.has(i):
				_did[i] = true
				var st: Dictionary = _boss_st if e[2] == "scorn" else _crew[e[2]]["st"]
				st["pose"] = e[3]
				st["pose_secs"] = e[4]
		_slap(dt)
		Soldiers.animate(_boss, _boss_st, dt)
	_flash = maxf(0.0, _flash - dt * 2.6)
	_glow.light_energy = _flash * 2.4 * (0.8 + 0.2 * sin(_clock * 40.0))
	# ---- the mountain
	if _cut == BOOM and _t > GOES and _volcano.t < 0.0:
		_volcano.erupt()
		_flash = 1.0
	if _volcano.t >= 0.0:                         # it's red in here from now on
		_flash = maxf(_flash, 0.34 + 0.10 * sin(_clock * 6.1) * sin(_clock * 2.3))
	# ---- the jets
	while _ran < RUNS.size() and _clock >= float(RUNS[_ran][0]):
		var r: Array = RUNS[_ran]
		_ran += 1
		var s := Strike.new()
		game.add_child(s)
		s.run(game, _on_ground(float(r[1]), float(r[2])), _on_ground(float(r[3]), float(r[4])), int(r[5]), _bomb)
	# bombs fall a little to the left or right, as luck has it: what still stands after the last of them comes down, too
	if _clock > 37.4 and not _all_down and game.level.has_method("ruin_the_rest"):
		_all_down = true
		game.level.ruin_the_rest()
	# and afterwards what was stored there goes up by itself
	if _clock > _bang_t and _clock < 42.0:
		_bang_t = _clock + randf_range(0.7, 1.5)
		var q := _on_ground(randf_range(95, 225), randf_range(50, 185))
		if game.fx:
			game.fx.explosion(q + Vector3(0, 1.0, 0), Vector3.UP, randf_range(4.0, 8.0), "ground")
		game.bank.play("boom/cannon", q, 4.0, randf_range(0.6, 0.9))
		_flash = maxf(_flash, 0.6)


## The slowest slap in the world, and the only thing Flash has ever said.
func _slap(dt: float) -> void:
	if _cut == SLAP:
		if _t > SWINGS and not _did.has("up"):
			_did["up"] = true
			_sloth_st["slap"] = int(_sloth_st["slap"]) + 1
			game.bank.play_flat("sloth/up", -8.0)
		if _t > HITS and not _did.has("hit"):
			_did["hit"] = true
			game.bank.play_flat("sloth/slap", 2.0)
			game.bank.play_flat("sloth/stars", -8.0)
			game._shake = maxf(game._shake, 0.5)
		_stars.visible = _t > HITS + 0.25
	elif _cut in [CHILD, BOOM]:
		_stars.visible = _cut == CHILD or _t < GOES + 0.6
	if _cut in [SLAP, CHILD]:
		_sloth_st["look_at"] = _sloth.to_local(_boss.global_position + Vector3(0, 1.25, 0))
	if _stars.visible:
		var h := _boss.find_child("Skeleton*", true, false) as Skeleton3D
		var p := _boss.position + Vector3(0.1, 1.45, 0.05)
		if h:
			var b := h.find_bone("Neck")
			if b >= 0:
				p = _cabin.to_local(h.global_transform * h.get_bone_global_pose(b).origin) + Vector3(0, 0.38, 0)
		_stars.position = _stars.position.lerp(p, 1.0 if _stars.position == Vector3.ZERO else minf(1.0, dt * 12.0))
		_stars.rotation.y += dt * 4.5
		for c in _stars.get_children():
			(c as Node3D).rotation.y -= dt * 7.0
	Animals.animate(_sloth, _sloth_st, dt)


func _on_ground(x: float, y: float) -> Vector3:
	var p: Vector3 = game.mission._pt([x, y])
	p.y = game.level.ground_at(p.x, p.z)
	return p


func _bomb(p: Vector3, _r: float) -> void:
	_flash = 1.0
	if game.level.has_method("bombed"):
		game.level.bombed(p, 13.0)
	if _smoke and randf() < 0.12:
		_smoke.wreck_fire(p + Vector3(0, 0.8, 0), randf_range(2.6, 4.4), 3600.0)


func _process(dt: float) -> void:
	if not _on:
		return
	_all += dt
	var limit := 8.0
	for c in SHOTS:
		limit += float(c)
	if _all > limit:
		print("LINE the flight home took too long and was ended")
		_end()


func _end() -> void:
	if not _on:
		return
	game.mission.done = _was_done
	if "_ruined" in game.level:
		print("LINE the flight home is over after %.0f s, %d of %d buildings down" % [_clock, game.level._ruined.size(), game.level._houses.size()])
	if _smoke:
		game.level.ruin_fx = null
		_smoke.queue_free()
	_volcano.stop()
	_hid.clear()                               # (nobody comes back: they've all gone home)
	super._end()
