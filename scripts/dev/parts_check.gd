extends SceneTree
## What you bought for a gun must be on it from the first moment of a level, before you press anything (the owner, 2026-12-26: "it doesn't
## always show up, but it does after a while": it came when you changed guns). Starts a real level again for every part that fits the guns of one class:
##   godot --headless --fixed-fps 60 --path . -s res://scripts/dev/parts_check.gd -- --line-hands --profile=test_parts --kit=heavy --no-fx
## --line-level=N another level (or --line-mode=force|flags|hunt), --quick: only one start with everything on, --picture=<folder> (needs a window)
## what it looks like. Over the Wi-Fi: one copy with --wifi-host --people=2 --line-auto, one with --wifi-join=127.0.0.1 --line-auto, the same --port.

var bad := 0
var n := 0
var _pictures := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(what: String, yes: bool, more := "") -> void:
	n += 1
	if not yes:
		bad += 1
	print("%s %s %s" % ["PASS" if yes else "FAIL", what, more])


func wait(s: float) -> void:
	for i in int(s * 60.0):
		await physics_frame


func tap(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		if down:
			Input.action_press(action)
		else:
			Input.action_release(action)
		await wait(0.07)


func _run() -> void:
	await process_frame
	var st: Node = root.get_node("Settings")
	var pr: Node = root.get_node("Profile")
	var Arms: GDScript = load("res://scripts/line/arms.gd")
	var G: GDScript = load("res://scripts/line/guns.gd")
	var kit: String = st.arg("kit", "rifleman")
	# every start: {gun: [parts]}, and which pistol
	var starts := []
	var guns: Array = G.KIT[kit]["guns"]
	var main := str(guns[0])
	for p in Arms.parts_for(main):
		starts.append([{main: [p]}, "pistol"])
	for side in Arms.SIDES:
		var all := {}
		for id in guns:
			id = side if str(id) == "pistol" else str(id)
			all[id] = []
			for place in Arms.PLACES:
				var fits: Array = Arms.parts_for(id).filter(func(p): return Arms.PARTS[p]["place"] == place)
				if not fits.is_empty():
					all[id].append(fits.back())
		starts.append([all, side])
	if st.has_arg("quick"):
		starts = [starts.back()]
	if st.has_arg("wifi-host") or st.has_arg("wifi-join"):
		for id in G.GUNS:                    # (the lobby says which soldier you are)
			if id != "gl40" and not starts.back()[0].has(id):
				starts.back()[0][id] = Arms.parts_for(id).filter(func(p): return p in ["x3", "x10", "holo", "dot", "suppressor"] and not (p == "holo" and id in ["rifle", "mg"]))
		await _wifi(starts.back(), st, pr, Arms)
		return
	for s in starts:
		await _start(s[0], s[1], st, pr, Arms, G)
	print("PARTS %s: %d checks, %d failed" % [kit, n, bad])
	st.quit_game(0 if bad == 0 else 1)


func _shop(want: Dictionary, side: String, pr: Node, Arms: GDScript) -> void:
	pr.data["line_cash"] = 90000
	pr.data.erase("line_arms")
	if side != "pistol":
		Arms.buy_side(side)
	for id in want:
		for p in want[id]:
			Arms.buy(id, p)


## With friends: from the lobby, and both the host and who joins have theirs in their hands from the first moment.
func _wifi(s: Array, st: Node, pr: Node, Arms: GDScript) -> void:
	var Guns: GDScript = load("res://scripts/line/view_guns.gd")
	var who := "host" if st.has_arg("wifi-host") else "friend"
	_shop(s[0], s[1], pr, Arms)
	change_scene_to_file("res://scenes/line_start.tscn")
	while current_scene == null or current_scene.get("me") == null:
		await process_frame
	var g := current_scene
	var id := str(g.me.gun()["id"])
	var key: String = Guns.key(id, Arms.fitted(id))
	ok("%s: in your hands at the start" % who, "+" in key and g.view.name_ == key and g.view._next == "", "%s, should be %s" % [g.view.name_, key])
	await wait(12.0)
	ok("%s: your pistol is the one you chose" % who, g.me.guns.any(func(q): return q["id"] == s[1]))
	for u in g.people():
		if u != g.me and g.wire.host:
			ok("host: the friend's guns have the friend's parts", u.guns.any(func(q): return not (q["fit"] as Dictionary).is_empty()), str(u.guns.map(func(q): return [q["id"], q["fit"]])))
	print("PARTS wifi %s: %d checks, %d failed" % [who, n, bad])
	await wait(4.0)
	st.quit_game(0 if bad == 0 else 1)


func _start(want: Dictionary, side: String, st: Node, pr: Node, Arms: GDScript, G: GDScript) -> void:
	var Guns: GDScript = load("res://scripts/line/view_guns.gd")
	_shop(want, side, pr, Arms)
	if current_scene:
		var old := current_scene
		change_scene_to_file("res://scenes/line.tscn")
		while is_instance_valid(old):
			await process_frame
	else:
		change_scene_to_file("res://scenes/line.tscn")
	while current_scene == null or current_scene.get("me") == null:
		await process_frame
	var g := current_scene
	await wait(0.2)
	var me: Node = g.me
	var v: Node = g.view
	var t := str(want)
	var main := str(me.gun()["id"])
	var key: String = Guns.key(main, Arms.fitted(main))
	ok("%s: in your hands at the start" % t, v.name_ == key and v._next == "", "%s, should be %s" % [v.name_, key])
	ok("%s: every gun has what's on it" % t, me.guns.all(func(q): return q["fit"] == Arms.fitted("rifle" if q["id"] == "gl40" else q["id"])))
	await wait(1.5)
	if g.mission.step == 0 or not g.playing:
		await tap("up")                     # the ride, or a hunt's film
		await wait(0.8)
	me.max_hp = 100000.0
	me.hp = me.max_hp
	if st.has_arg("picture"):
		await wait(1.0)
		_picture(st, key)
	await _sights(g, main, t, st, Arms, G)
	# and every other gun with its key, and back again
	for k in [1, 3, 2]:
		var i: int = g.gun_at(k)
		if i < 0:
			continue
		await tap("weapon%d" % k)
		await wait(1.6)
		var id := str(me.guns[i]["id"])
		var must: String = Guns.key(id, me.guns[i]["fit"])
		ok("%s: key %d" % [t, k], me.slot == i and v.name_ == must, "%s, should be %s" % [v.name_, must])
		await _sights(g, id, t, st, Arms, G)


func _picture(st: Node, what: String) -> void:
	_pictures += 1
	root.get_texture().get_image().save_png("%s/%d_%s.png" % [st.arg("picture"), _pictures, what])


## Aim: what you look through must be what you bought.
func _sights(g: Node, id: String, t: String, st: Node, Arms: GDScript, G: GDScript) -> void:
	var optic := str(Arms.fitted(id).get("optic", ""))
	if optic == "":
		return
	var p: Dictionary = Arms.PARTS[optic]
	await tap("zoom")
	await wait(0.6)
	var z := float(p.get("set", {}).get("zoom", 0.0))
	var scope: String = optic if optic in ["x3", "x10"] else ""
	ok("%s: aiming with the %s" % [t, p["name"]], g.me.ads > 0.93 and g.view.scope_kind() == scope and (z == 0.0 or absf(g._zoom_now() - z) < 0.05), "x%.2f, picture '%s'" % [g._zoom_now(), g.view.scope_kind()])
	if st.has_arg("picture"):
		_picture(st, "%s_%s" % [id, optic])
	await tap("zoom")
	await wait(0.4)
