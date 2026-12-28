extends RefCounted
## Where you are in the story (the owner, 2026-12-28: "it does not really auto advance to the next one, like if you go in the team room, then
## continue you have no idea where you left off or what is coming next").
##   A level that's won moves you on at once (mission_base._finish -> won()), whatever you press afterwards or if you close the game.
##   The start screen, the team room, the results and the lobby all ask here where you are, so they always say the same.
##   Which levels are finished: Profile.data["line_best"] (finishing is the first medal, so every finished level is in it).
##   A quick battle picks its map with "line_map": it used to share "line_level", so choosing a map moved you about in the story.
## Test with real clicks: scripts/dev/campaign_clicks.gd

const Levels := preload("res://scripts/line/levels.gd")
const Beasts := preload("res://scripts/line/beasts.gd")
const GOLD := Color(1.0, 0.82, 0.38)


static func last() -> int:
	return Levels.ROWS.size()


static func mode() -> String:
	var m := Settings.arg("line-mode", str(Profile.data.get("line_mode", "story")))
	return m if m in ["story", "force", "flags", "hunt"] else "story"


static func finished(n: int) -> bool:
	return int((Profile.data.get("line_best", {}) as Dictionary).get(str(n), 0)) > 0


static func medals(n: int) -> int:
	return clampi(int((Profile.data.get("line_best", {}) as Dictionary).get(str(n), 0)), 0, 4)


static func count() -> int:
	return range(1, last() + 1).filter(func(n): return finished(n)).size()


## The level the story goes on with.
static func at() -> int:
	var n := int(Profile.data.get("line_level", 1))
	return n if n >= 1 and n <= last() and Levels.ready(n) else 1


## The map a quick battle is on.
static func map() -> int:
	var n := int(Profile.data.get("line_map", at()))
	return n if n >= 1 and n <= last() and Levels.ready(n) else 1


## The first one you haven't finished, from `from` on and then from the start. 0 = you've finished them all.
static func unfinished(from := 1) -> int:
	for i in last():
		var n := (from - 1 + i) % last() + 1
		if Levels.ready(n) and not finished(n):
			return n
	return 0


## What comes after level n, once it's in the book. The first time you finish it: the next one you haven't done yet (0 = that was everything).
## An old one, played again: simply the one after it. With friends always the one after it: they haven't all done the same ones.
static func after(n: int, new: bool, together := false) -> int:
	if n < last() and Levels.ready(n + 1) and (together or not new):
		return n + 1
	return unfinished(n % last() + 1)


## Level n is won: that's where you are now. Gives back what comes next, 0 = nothing's left. (The test player on his own stays where he
## is, or the next test would start on another level.)
static func won(n: int, new: bool, together := false) -> int:
	var next := after(n, new, together)
	if together or not Settings.has_arg("line-auto"):
		Profile.data["line_level"] = maxi(1, next)
	return next


## A place picked by hand: a level of the story, a map for a battle or a monster.
static func pick(n: int, how := "") -> void:
	Profile.data[{"hunt": "line_hunt", "force": "line_map", "flags": "line_map"}.get(how if how != "" else mode(), "line_level")] = n


static func picked(how := "") -> int:
	return map() if (how if how != "" else mode()) in ["force", "flags"] else at()


## Once, for whoever played before 1.0.6: they stand on the level they finished last. (Called when the game is opened.)
static func settle() -> void:
	if Profile.data.has("line_story"):
		return
	Profile.data["line_story"] = 1
	Profile.data["line_map"] = at()
	if finished(at()):
		Profile.data["line_level"] = maxi(1, unfinished(at()))
	Profile.save()


# ---------------------------------------------------------------- in words
static func title(n: int) -> String:
	return "Level %d: %s" % [n, Levels.row(n)["name"]]


static func stars(n: int) -> String:
	return "★".repeat(medals(n)) + "☆".repeat(4 - medals(n))


## The big button on the start screen.
static func go_words() -> String:
	var n := at()
	match mode():
		"hunt":
			return "START THE HUNT"
		"force", "flags":
			return "START THE BATTLE"
	if finished(n):
		return "PLAY LEVEL %d AGAIN" % n
	if count() == 0 and n == 1:
		return "START THE MISSION"
	return ("CONTINUE: LEVEL %d" if n == 1 or finished(n - 1) or n == unfinished() else "START LEVEL %d") % n


## What's under the numbers: how far you are, and what's coming.
static func about() -> String:
	var n := at()
	var row: Dictionary = Levels.row(n)
	var c := count()
	if finished(n):
		var new := unfinished(n)
		return "%s.  You've finished this one: %s  %s" % [title(n), stars(n), "You've finished all %d! Play any of them again." % last() if new == 0 else "Still new for you: %s." % title(new)]
	if c == 0:
		return "Level %d of %d: %s.  %s" % [n, last(), row["name"], row["where"]]
	return "You've finished %d of %d.  %s: %s.  %s" % [c, last(), "The only one left" if c == last() - 1 else "Next", title(n), row["where"]]


## The button in the team room: [what it is, which one].
static func next_words() -> Array:
	match mode():
		"hunt":
			return ["START THE HUNT", str(Beasts.row(clampi(int(Profile.data.get("line_hunt", 1)), 1, Beasts.ROWS.size()))["name"])]
		"force", "flags":
			return ["START THE BATTLE", str(Levels.row(map())["name"])]
	return ["PLAY AGAIN" if finished(at()) else ("FIRST MISSION" if count() == 0 and at() == 1 else "NEXT MISSION"), title(at())]


## On a number button: a finished level has a green tick, the next one you haven't finished says NEXT.
static func mark(b: Button, n: int, how: String) -> void:
	if how != "story":
		return
	if finished(n):
		var c := Vector2(b.size.x - 13, 11)
		var tick := PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 4), c + Vector2(6, -5)])
		b.draw_polyline(tick, Color(0.02, 0.05, 0.02, 0.9), 6.0, true)
		b.draw_polyline(tick, Color(0.45, 0.95, 0.45), 3.0, true)
	elif n == unfinished(at()) and count() > 0:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), GOLD, false, 3.0)
		b.draw_rect(Rect2(6, b.size.y - 8, b.size.x - 12, 13), GOLD)
		b.draw_string(ThemeDB.fallback_font, Vector2(6, b.size.y + 3), "NEXT", HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 12, 12, Color(0.08, 0.07, 0.05))


## A button nobody can miss.
static func golden(b: Button) -> void:
	for st in [["normal", GOLD], ["hover", Color(1.0, 0.9, 0.55)], ["pressed", Color(0.85, 0.66, 0.25)], ["focus", GOLD]]:
		var box := StyleBoxFlat.new()
		box.bg_color = st[1]
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		if st[0] == "focus":
			box.draw_center = false
			box.border_color = Color.WHITE
			box.set_border_width_all(2)
		b.add_theme_stylebox_override(st[0], box)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(cn, Color(0.08, 0.07, 0.05))


## Making a town and everybody in it takes some seconds: say where you're going. Then the level.
static func off_we_go(over: Node) -> void:
	var how := mode()
	var top := ""
	var big := ""
	var small := ""
	if how == "hunt":
		var b: Dictionary = Beasts.row(clampi(int(Profile.data.get("line_hunt", 1)), 1, Beasts.ROWS.size()))
		top = "MONSTER HUNT"
		big = str(b["name"])
		small = "%s.  %s" % [b["title"], b["where"]]
	else:
		var r: Dictionary = Levels.row(picked())
		top = "LEVEL %d OF %d" % [at(), last()] if how == "story" else ("CAPTURE THE FLAG" if how == "flags" else "QUICK BATTLE")
		big = str(r["name"])
		small = "%s\n%s" % [r["clock"], r["where"]] if how == "story" else str(r["clock"])
	print("STORY off to %s, %s" % [top, big])
	var back := ColorRect.new()
	back.name = "Loading"
	back.color = Color(0.01, 0.015, 0.02, 0.93)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(back)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	back.add_child(v)
	for q in [[top, 28, Color(0.92, 0.92, 0.9)], [big.to_upper(), 64, GOLD], [small, 26, Color(0.92, 0.92, 0.9)], ["Your squad is packing. A few seconds...", 20, Color(0.75, 0.75, 0.72)]]:
		var l := Label.new()
		l.text = q[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", q[1])
		l.add_theme_color_override("font_color", q[2])
		v.add_child(l)
	var tree := over.get_tree()
	for i in 3:                          # so it's on the screen before the work starts
		await tree.process_frame
	tree.change_scene_to_file("res://scenes/line.tscn")
