extends Node
## The animal that helps you: who it is, what it does for you, what you do, and whether it's ready. The same way in every level.
## (The owner, 2026-12-27, after playing level 7: "it was great and clear. The role of the animals could be more clear on some levels".)
##   a card      bottom right, over your guns: its face, its name, what it's doing now, how long it rests, what it has done for you so far
##   "meet"      the first time it can do something for you: a big card with what it does and what you press
##   a name      over the animal, wherever it is
##   a scene     the first time it does its job you see it from close by, a few seconds (Space: on with it)
## What's true right now comes from the mission: mission_base.gd helper(). This file only shows it, on every computer by itself.

const Animals := preload("res://scripts/battle/models_animal.gd")
const Farewell := preload("res://scripts/line/farewell.gd")
const Keys := preload("res://scripts/line/keys.gd")
const COAT := Color(1.0, 0.80, 0.50)          # the colour of everything an animal has to do with
const MEET := 10.0                             # seconds the big card stays

## who: after its name.  does: what it's for.  you: what you do.  f: what F says in the list of buttons ("" = F does nothing here).
## did: what it has done, with the number.  row: the same on the last page.
const WHO := {
	"barnaby": {"who": "the donkey", "does": "He carries the bombs up to the fort's back gate.", "you": "Stand beside him and press F. When he's safe, press B.", "f": "send Barnaby", "did": "", "row": ""},
	"pigeon": {"who": "the spy pigeon", "does": "He flies ahead and finds the enemies for you.", "you": "Press F. Everybody he sees gets a red mark, even behind walls.", "f": "send Pip to look", "did": "enemies found: %d", "row": "Enemies Pip found"},
	"saint_bernard": {"who": "the rescue dog", "does": "He runs to whoever is down, you too, and gets them up again.", "you": "No button. If you go down, wait for him: he's coming.", "f": "", "did": "back on their feet: %d", "row": "People Bruno got back up"},
	"giant_rat": {"who": "the mine finder", "does": "She smells the mines and pulls a green string past them.", "you": "Walk on her string. A red flag is a mine. F: she hurries up.", "f": "hurry, Peanut!", "did": "mines found: %d", "row": "Mines Peanut found"},
	"gorilla": {"who": "and his gorillas", "does": "They rush at whatever you look at: soldiers, trucks, weak walls.", "you": "Look at it and press F. Then stand back and watch.", "f": "send the gorillas", "did": "", "row": ""},
	"duchess": {"who": "the camel", "does": "She carries the big bomb to the hangar door.", "you": "Stand beside her and press F. When she's safe, press B.", "f": "send Duchess", "did": "", "row": ""},
	"flash": {"who": "the sloth", "does": "He sneaks up behind soldiers. SLAP! And he carries bombs.", "you": "Look at a soldier or a bulldozer and press F.", "f": "send Flash", "did": "", "row": ""},
	"llama": {"who": "the llama", "does": "She spits at the guards. They run, and forget all about you.", "you": "Look at some soldiers and press F. Then walk past them, or shoot.", "f": "send Carmen to spit", "did": "guards spat at: %d", "row": "Guards Carmen spat at"},
	"kangaroo": {"who": "the kangaroo", "does": "She kicks soldiers over, and hops off with your bomb packs.", "you": "Look at a soldier or at a gold mark and press F.", "f": "send Matilda", "did": "jobs done: %d", "row": "Kicks and parcels from Matilda"},
	"elephant": {"who": "the elephant", "does": "She pushes over trucks and armoured cars, and clears the road.", "you": "Look at a truck and press F.", "f": "send Lotus to push", "did": "pushed away: %d", "row": "Trucks Lotus pushed away"},
	"snow_monkey": {"who": "the snow monkey", "does": "He steals the keys for the locked doors on the train.", "you": "Look at a locked door and press F.", "f": "Momo gets the key", "did": "keys stolen: %d", "row": "Keys Momo stole"},
	"quokka": {"who": "small and round", "does": "You let their friends out. Now they bring you grenades!", "you": "Walk up to one: the grenade is yours. Throw it with G.", "f": "", "did": "", "row": ""},          # (level 9, besides Matilda)
	"polar_bear": {"who": "the polar bear", "does": "He ROARS, and every soldier near him runs away.", "you": "When soldiers are near, press F. While they run: go, or shoot.", "f": "send Snowball to roar", "did": "chased away: %d", "row": "Soldiers Snowball chased away"},
}

const HEADS := {"quokka": {"head": Vector3(0, 0.345, -0.10), "size": 0.3}}          # (who isn't in the goodbyes' own list)

var game: Node
var hud: CanvasLayer
var face: Texture2D = null
var film := {}                     # {node, at, t, secs, pos, words}: the camera is with it now
var _face_of := ""
var _studio: SubViewport = null
var _met := {}                     # kind -> it has been introduced
var showing := ""                  # whose big card it is
var _meet_t := 0.0                 # the big card is there for this long still
var bottom := 0.0                  # where it ends: a banner goes under it
var ready_for := 0.0               # seconds since it could go again
var _news := ""                    # what it has just done for you
var _news_t := 0.0
var _said_n := 0
var _now := {}                     # what the mission says, once a frame


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	process_mode = Node.PROCESS_MODE_PAUSABLE


## What the level says about its animal just now ({} = there's nothing to show).
func now() -> Dictionary:
	return _now


func row() -> Dictionary:
	return WHO.get(str(_now.get("kind", "")), {})


## An animal that doesn't wait for a button (Bruno): then F isn't in the list at all.
func no_key(kind: String) -> bool:
	return WHO.has(kind) and WHO[kind]["f"] == ""


func key_word(else_: String) -> String:
	return str(_now.get("word", row().get("f", else_))) if not _now.is_empty() else else_


## For somebody who's down, when the dog is on his way ("" = he isn't).
func rescue() -> String:
	if str(_now.get("kind", "")) != "saint_bernard" or int(game.mission.get("_dog_for")) != int(game.me.uid) or not is_instance_valid(_now["node"]):
		return ""
	var d: float = _now["node"].global_position.distance_to(game.me.global_position)
	return "Bruno is coming: %d m. Stay where you are!" % ceili(d) if d > 2.2 else "Bruno has got you. Hold on!"


## F would do something in this part of the level (keys.gd). 0 no, 1 yes, 2 right now, with what you're looking at.
func key_state() -> int:
	if _now.is_empty() or not bool(_now["f"]) or not bool(_now["card"]):
		return 0
	return 2 if bool(_now["ready"]) and str(game.mission.f_hint()) != "" else 1


func _process(dt: float) -> void:
	var m: Node = game.mission
	if m == null or game.me == null or m.step == 0 or m.done:
		_now = {}
		return
	_now = m.helper()
	_news_t = maxf(0.0, _news_t - dt)
	if _now.is_empty():
		_meet_t = 0.0
		return
	ready_for = ready_for + dt if bool(_now["ready"]) and bool(_now["card"]) and _meet_t <= 0.0 else 0.0
	if _face_of != str(_now["kind"]):
		_photo(str(_now["kind"]))
	if _meet_t > 0.0:
		_meet_t = maxf(0.0, _meet_t - dt)
	elif bool(_now["meet"]) and bool(_now["card"]) and not _met.has(_now["kind"]) and game.playing and Settings.line_help and hud.quiet() and film.is_empty():
		_met[_now["kind"]] = true
		_meet_t = MEET
		showing = str(_now["kind"])
		print("LINE meet %s: %s | %s" % [_now["name"], row().get("does", ""), row().get("you", "")])


func meeting() -> bool:
	return _meet_t > 0.0


func has_met(kind: String) -> bool:
	return _met.has(kind)


## It has just done something for you: said once, in the middle, and on its card for a while.
func say(t: String) -> void:
	_said_n += 1
	print("LINE helped: ", t)
	_news = t
	_news_t = 7.0
	hud.got("helper", t)


func say_count() -> int:                # (for the tests)
	return _said_n


func last_said() -> String:
	return _news


# ---------------------------------------------------------------- its face
## One picture of the real model, taken once.
func _photo(kind: String) -> void:
	_face_of = kind
	face = null
	if is_instance_valid(_studio):
		_studio.queue_free()
		_studio = null
	if DisplayServer.get_name() == "headless" or not Farewell.WHO.has(kind) and not HEADS.has(kind):
		return
	var w: Dictionary = Farewell.WHO.get(kind, HEADS.get(kind))
	_studio = SubViewport.new()
	_studio.size = Vector2i(192, 192)
	_studio.own_world_3d = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_studio)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.38, 0.42) if kind != "polar_bear" else Color(0.12, 0.20, 0.32)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.55
	_studio.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 2.6, 0)          # from the front and above: it looks towards -Z
	sun.light_energy = 1.25 if kind != "gorilla" else 3.0          # (dark fur)
	_studio.add_child(sun)
	var n: Node3D = Animals.build(kind, 0 if kind in ["gorilla", "flash"] else 1)
	_studio.add_child(n)
	Animals.animate(n, {"speed": 0.0}, 0.05)
	var cam := Camera3D.new()
	_studio.add_child(cam)
	var head: Vector3 = w["head"]
	var s: float = float(w["size"])
	cam.fov = 32.0
	cam.near = 0.02
	var from: Array = {"pigeon": [0.40, 0.55], "giant_rat": [0.46, 0.75], "elephant": [4.3, 0.30], "quokka": [0.52, 0.42], "gorilla": [1.55, 0.35]}.get(kind, [0.35 + s * 0.95, 0.55])          # how far away, how much from the side
	cam.position = head + Vector3(float(from[1]), 0.16, -1.0).normalized() * float(from[0])
	cam.look_at_from_position(cam.position, head + Vector3(0, -0.04 * s, 0.10 * s), Vector3.UP)
	cam.current = true
	face = _studio.get_texture()
	for i in 4:                            # (the first frames may still be without its colours)
		await get_tree().process_frame
	if is_instance_valid(_studio):
		_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ---------------------------------------------------------------- on the screen
func _face(at: Rect2, a := 1.0) -> void:
	hud.draw.draw_rect(at.grow(2), Color(COAT, a))
	hud.draw.draw_rect(at, Color(0.10, 0.12, 0.13, a))
	if face:
		hud.draw.draw_texture_rect(face, at, false, Color(1, 1, 1, a))


func _cap(p: Vector2, lit: bool, a := 1.0) -> float:
	var t := "Pad left" if Keys.pad() else "F"
	var w := maxf(26.0, hud._wide(t, 15) + 12.0)
	hud.draw.draw_rect(Rect2(p.x, p.y - 17, w, 23), Color(COAT if lit else Color(0.5, 0.5, 0.48), a))
	hud.draw.draw_rect(Rect2(p.x + 1.5, p.y - 15.5, w - 3, 18), Color(0.13, 0.14, 0.15, a))
	hud._txt(p + Vector2(w * 0.5, 0), t, 15, Color(COAT if lit else Color(0.75, 0.75, 0.72), a), HORIZONTAL_ALIGNMENT_CENTER)
	return w


## Bottom right, over your guns.
func paint_card(sz: Vector2) -> void:
	if _now.is_empty() or not bool(_now["card"]):
		return
	var r := Rect2(sz.x - 28.0 - 336.0, sz.y - 34.0 - 74.0 - 74.0 - 92.0, 336.0, 82.0)
	var ready_: bool = _now["ready"]
	hud.draw.draw_rect(r, Color(0.02, 0.03, 0.03, 0.60))
	hud.draw.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), COAT)
	_face(Rect2(r.position + Vector2(10, 7), Vector2(68, 68)), 1.0)
	var x := r.position.x + 90.0
	var y := r.position.y + 23.0
	hud._txt(Vector2(x, y), str(_now["name"]), 21, COAT)
	hud._txt(Vector2(x + hud._wide(str(_now["name"]), 21) + 7.0, y), str(row().get("who", "")), 13, hud.DIM)
	y += 24.0
	var say_ := str(_now["now"])
	var c: Color = hud.GOLD if ready_ else hud.INK
	if bool(_now["f"]):
		x += _cap(Vector2(x, y), ready_) + 7.0
	hud._txt(Vector2(x, y), say_, 15, c)
	x = r.position.x + 90.0
	var of := float(_now["of"])
	if of > 0.0 and float(_now["wait"]) > 0.0:                  # how much longer it rests
		var k := clampf(1.0 - float(_now["wait"]) / of, 0.0, 1.0)
		hud.draw.draw_rect(Rect2(x, y + 9, 234, 6), Color(0, 0, 0, 0.6))
		hud.draw.draw_rect(Rect2(x, y + 9, 234 * k, 6), COAT)
	elif _news_t > 0.0:
		hud._txt(Vector2(x, y + 20), _news, 13 if hud._wide(_news, 13) < 238.0 else 11, Color(hud.GREEN, minf(1.0, _news_t)))
	elif str(_now["did"]) != "":
		hud._txt(Vector2(x, y + 20), str(_now["did"]), 13, hud.DIM)


## The first time: who it is, what it does, what you do.
func paint_meet(sz: Vector2) -> void:
	if _meet_t <= 0.0 or _now.is_empty():
		return
	var a := minf(1.0, minf((MEET - _meet_t) * 4.0, _meet_t * 2.0))
	var w: Dictionary = row()
	# between the list of what to do and the map: in two lines each where there's no room
	var left := 28.0 + minf(430.0, sz.x * 0.3) + 14.0
	var right: float = hud.map.small_rect(sz).position.x - 18.0
	var wide := minf(maxf(420.0, maxf(hud._wide(str(w["does"]), 19), hud._wide(str(w["you"]), 19))) + 156.0, right - left)
	var room := wide - 150.0
	var one := 31.0
	var tall := 124.0
	for t in [w["does"], w["you"]]:
		tall += 26.0 if hud._wide(str(t), 19) > room else 0.0
	var r := Rect2(clampf(sz.x * 0.5 - wide * 0.5, left, right - wide), 72.0 if game.mission.progress < 0.0 else 136.0, wide, tall)          # (under the bar, while you hold a place)
	bottom = r.end.y
	hud.draw.draw_rect(r, Color(0.02, 0.03, 0.03, 0.80 * a))
	hud.draw.draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color(COAT, a))
	_face(Rect2(r.position + Vector2(16, 12), Vector2(100, 100)), a)
	var x := r.position.x + 132.0
	hud._txt(Vector2(x, r.position.y + 36), "%s, %s" % [str(_now["name"]).to_upper(), w["who"]] if _now["kind"] != "gorilla" else "TUMBO %s" % w["who"], 26, Color(COAT, a))
	var h: float = hud._para(Vector2(x, r.position.y + 70), str(w["does"]), 19, Color(hud.INK, a), room)
	hud._para(Vector2(x, r.position.y + 70 + maxf(one, h + 5.0)), str(w["you"]), 19, Color(hud.GOLD, a), room)


## Its name over it, so that you see where it is and what it's up to.
func paint_name(sz: Vector2) -> void:
	if _now.is_empty() or game.me.ads > 0.5:
		return
	for o in _now.get("more", []):                # the others who came along (level 13)
		name_over(sz, o[0], float(o[2]), str(o[1]), str(o[3]) if o.size() > 3 else "", o.size() > 4 and o[4])
	if bool(_now["tag"]):
		name_over(sz, _now["node"], float(_now["high"]), str(_now["name"]), str(_now["tell"]), _now["busy"])


func name_over(sz: Vector2, n, high: float, nm: String, tell: String, busy: bool) -> void:
	if not is_instance_valid(n) or not n.is_visible_in_tree():
		return
	var p: Vector3 = n.global_position + Vector3(0, high, 0)
	var far: float = game.me.global_position.distance_to(p)
	if far > (90.0 if busy else 45.0) or game.cam.is_position_behind(p):
		return
	var q: Vector2 = game.cam.unproject_position(p)
	if not Rect2(60, 90, sz.x - 120, sz.y - 200).has_point(q):
		return
	hud._txt(q, nm, 19 if busy else 15, Color(COAT, 1.0 if busy else 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	if tell != "":
		hud._txt(q + Vector2(0, 17), tell, 14, Color(hud.INK, 0.9), HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- the scene
func filming() -> bool:
	return not film.is_empty()


## The camera goes to `n`, who's doing its job at `at`, for `secs`.
func watch(n: Node3D, at: Vector3, secs: float, words: String, whom: Vector3) -> void:
	if not is_instance_valid(n):
		return
	_meet_t = 0.0
	film = {"node": n, "at": at, "whom": whom, "t": 0.0, "secs": secs, "pos": Vector3.INF, "words": words, "air": bool(game.mission._animal_flies)}
	print("LINE a scene with %s: %s" % [game.mission.animal_name, words])


## The same from one certain place, looking at one certain point (nobody of yours stands in the way: whoever would isn't drawn meanwhile).
func watch_from(n: Node3D, from: Vector3, look: Vector3, secs: float, words: String) -> void:
	watch(n, look, secs, words, look)
	if not film.is_empty():
		film["pos"] = from
		film["look"] = look


func _clear_view(on: bool) -> void:
	for u in game.fighters:
		if u.team != 1:
			continue
		var in_way := false
		if on:
			var a := Vector2(film["pos"].x, film["pos"].z)
			var b := Vector2(film["look"].x, film["look"].z)
			var p := Vector2(u.global_position.x, u.global_position.z)
			in_way = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b + (b - a).normalized() * 1.2)) < 1.25
		if in_way and not u.has_meta("aside"):
			u.set_meta("aside", u.visible)
			u.visible = false
		elif not in_way and u.has_meta("aside"):
			u.visible = u.get_meta("aside")
			u.remove_meta("aside")


func _over() -> void:
	if film.has("look"):
		_clear_view(false)
	film = {}


func skip() -> void:
	if float(film.get("t", 0.0)) > 0.4:
		_over()


func camera(dt: float) -> bool:
	if film.is_empty():
		return false
	var n = film["node"]
	film["t"] += dt
	if float(film["t"]) > float(film["secs"]) or not is_instance_valid(n) or game.mission.done or not game.me.active():
		_over()
		return false
	var cam: Camera3D = game.cam
	var t: float = film["t"]
	if film.has("look"):
		_clear_view(true)
		var k := smoothstep(0.0, 1.0, t / float(film["secs"]))
		cam.global_position = (film["pos"] as Vector3).lerp(film["look"], 0.16 * k)
		cam.look_at((film["look"] as Vector3).lerp(n.global_position + Vector3(0, 0.3, 0), 0.25 if n.global_position.distance_to(film["look"]) < 3.0 else 0.0), Vector3.UP)
		cam.fov = lerpf(48.0, 42.0, k)
		return true
	var s: float = float((Farewell.WHO.get(game.mission.animal_kind, {}) as Dictionary).get("size", 1.0))
	if film["air"]:                                  # behind it and above, looking down where it looks
		var f: Vector3 = -n.global_basis.z
		var want: Vector3 = n.global_position - f * 3.4 + Vector3(0, 1.5, 0)
		film["pos"] = want if film["pos"] == Vector3.INF else (film["pos"] as Vector3).lerp(want, minf(1.0, dt * 6.0))
		cam.global_position = film["pos"]
		cam.look_at((n.global_position as Vector3).lerp(film["at"], 0.22), Vector3.UP)
		cam.fov = 66.0
		return true
	var mid: Vector3 = (n.global_position as Vector3) + Vector3(0, 0.75 * s, 0)
	var two: bool = (film["whom"] as Vector3).distance_to(film["at"]) > 1.0          # it, and whoever it's about
	var middle: Vector3 = (film["at"] as Vector3).lerp(film["whom"], 0.5) + Vector3(0, 0.8 * s, 0)
	if film["pos"] == Vector3.INF:
		film["pos"] = _seat(middle, film["at"] if two else n.global_position, s * (0.75 if two else 1.0))
	cam.global_position = film["pos"]
	var to: Vector3 = middle.lerp(mid, 0.2) if two else mid.lerp(middle, 0.35)
	var off := Vector2(n.global_position.x - film["at"].x, n.global_position.z - film["at"].z).length()
	film["there"] = film.get("there", false) or off < 2.2
	if film["there"] and off > 2.9:                          # it has done it, and off it goes: stay with what it left there
		film["left"] = float(film.get("left", 0.0)) + dt
		to = to.lerp(middle - Vector3(0, 0.4 * s, 0), smoothstep(0.0, 0.8, float(film["left"])))
	if to.distance_to(cam.global_position) > 0.2:
		cam.look_at(to, Vector3.UP)
	var j: float = game._shake * game._shake * 0.05
	cam.rotation += Vector3(sin(t * 47.0), cos(t * 41.0), 0) * j * 0.4
	cam.fov = lerpf(58.0, 50.0, clampf(t / float(film["secs"]), 0.0, 1.0))
	return true


## Where the camera sees it best: to the side of the way it comes, nothing in between.
func _seat(at: Vector3, from: Vector3, s: float) -> Vector3:
	var along := at - from
	along.y = 0.0
	along = along.normalized() if along.length() > 0.3 else Vector3(0, 0, -1)
	var side := along.cross(Vector3.UP)
	var far := 3.0 + s * 3.0
	var best := at + side * far + Vector3(0, 1.0 + s * 0.6, 0)
	var bk := -1.0
	for q: Vector3 in [side - along * 0.2, -side - along * 0.2, side - along * 0.6, -side - along * 0.6, side * 0.8 + along * 0.7, side * -0.8 + along * 0.7, side, -side, along, side * 0.4 - along]:
		var p := _open_to(at + Vector3(0, 0.3, 0), at + q.normalized() * far + Vector3(0, 0.9 + s * 0.5, 0))
		var k := p.distance_to(at)
		if _open_to(p, from + Vector3(0, 0.9, 0)).distance_to(from + Vector3(0, 0.9, 0)) < 0.6:
			k += far * 0.5                              # it sees it coming, too
		var feet := at - Vector3(0, 0.62 * s, 0)
		if _open_to(p, feet).distance_to(feet) < 0.8:      # and down to its feet: no roof, no wall in the lower half of the picture
			k += far * 0.7
		if k > bk + 0.3:
			bk = k
			best = p
	best.y = maxf(best.y, game.level.ground_at(best.x, best.z) + 0.5 if game.level.floor_of(best) < 0 else best.y)
	return best


func _open_to(from: Vector3, p: Vector3) -> Vector3:
	var h: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, p, 1))
	return p if h.is_empty() else from.lerp(h["position"], 0.88)


## Over the scene: what you're looking at. For the pigeon the red marks, too: they are what it's all about.
func paint_film(sz: Vector2) -> void:
	if film.is_empty():
		return
	if film["air"]:
		hud._paint_marked(sz, 2.0)
	var a := minf(1.0, minf(float(film["t"]) * 4.0, (float(film["secs"]) - float(film["t"])) * 3.0))
	hud._txt(Vector2(sz.x * 0.5, sz.y * 0.13), str(film["words"]), 34, Color(COAT, a), HORIZONTAL_ALIGNMENT_CENTER)
