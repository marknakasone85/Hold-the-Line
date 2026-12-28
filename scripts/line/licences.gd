extends RefCounted
## Who made what, and the licences that go with it: LICENCES on the start screen, and the text files tools/build_all.sh puts next to
## the Windows and Linux programs (scripts/dev/write_licences.gd). Godot's own licence asks every game made with it to carry its text; so do
## the free parts Godot is built from. The engine itself hands us all of them, so this never goes out of date.
## The first two files are packed into the game by include_filter in export_presets.cfg.

const OURS := "res://LICENSE"
const SOUNDS := "res://sounds/CREDITS.md"
const GOLD := Color(1.0, 0.82, 0.38)


static func pages() -> Array:
	return [["This game", ours()], ["The sounds", sounds()], ["Godot Engine", godot()]]


## The game itself.
static func ours() -> String:
	return "JACOB'S WAR FRONT: HOLD THE LINE\n\nEvery picture, model, place and piece of music in this game was made for it, by code.\nThe sounds are recordings that people all over the world gave away: see the next page.\n\n%s\n" % FileAccess.get_file_as_string(OURS).strip_edges()


## Who recorded the sounds (all of them are CC0 or public domain).
static func sounds() -> String:
	var out := PackedStringArray()
	for l: String in FileAccess.get_file_as_string(SOUNDS).split("\n"):
		if l.begins_with("|---"):
			continue
		var t := l.trim_prefix("# ").trim_prefix("## ").trim_prefix("- ").replace("**", "").replace("`", "")
		var link := RegEx.create_from_string("\\[([^\\]]*)\\]\\((\\S+?\\)?)\\)(?=[^)]|$)")
		t = link.sub(t, "$1 ($2)", true)
		if t.begins_with("|"):
			t = "  -  ".join(Array(t.split("|", false)).map(func(c: String) -> String: return c.strip_edges())) + "\n"
		out.append(t)
	return "\n".join(out)


## Godot Engine and everything inside it.
static func godot() -> String:
	var out := PackedStringArray(["This game is made with Godot Engine (https://godotengine.org), under this licence:\n", Engine.get_license_text().strip_edges(), "",
		"Godot is built from these free parts, with thanks to everybody who made them:\n"])
	for c: Dictionary in Engine.get_copyright_info():
		out.append(str(c["name"]))
		for p: Dictionary in c["parts"]:
			for who: String in p["copyright"]:
				out.append("    (c) " + who)
			out.append("    Licence: " + str(p["license"]))
		out.append("")
	out.append("The licences named above, in full:\n")
	var all: Dictionary = Engine.get_license_info()
	for k: String in all:
		out.append("---------------- %s\n" % k)
		out.append(str(all[k]).strip_edges() + "\n")
	return "\n".join(out)


## The page itself, over the start screen. BACK or Esc closes it.
static func popup(over: Control) -> void:
	if over.has_node("Licences"):
		return
	var back := ColorRect.new()
	back.name = "Licences"
	back.color = Color(0.01, 0.015, 0.02, 0.94)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 70 if s in ["left", "right"] else 44)
	back.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var text := RichTextLabel.new()
	text.name = "Text"
	text.bbcode_enabled = false
	text.selection_enabled = true
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.focus_mode = Control.FOCUS_ALL
	text.add_theme_font_size_override("normal_font_size", 18)
	text.add_theme_color_override("default_color", Color(0.9, 0.9, 0.87))
	var group := ButtonGroup.new()
	var first: Button = null
	for p in pages():
		var b := _button(top, p[0])
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(func() -> void:
			text.text = p[1]
			text.scroll_to_line(0))
		(load("res://scripts/line/version.gd") as GDScript).gold(b)
		if first == null:
			first = b
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var close := _button(top, "BACK")
	close.name = "Back"
	close.pressed.connect(back.queue_free)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	var sc := Shortcut.new()
	sc.events = [esc]
	close.shortcut = sc
	v.add_child(text)
	over.add_child(back)
	first.button_pressed = true
	first.pressed.emit()
	close.grab_focus.call_deferred()


static func _button(v: Control, s: String) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(190, 44)
	b.add_theme_font_size_override("font_size", 19)
	v.add_child(b)
	return b
