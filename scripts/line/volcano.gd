extends Node3D
## Scorn's volcano goes up, in the flight home (home.gd; the owner, 2027-01-02: "then the volcano erupts anyways and takes everything out... it is
## clear the lava got everything"). Looks only: everybody, the animals first, left the island long ago.
##   setup(game)      the shapes, a few rows a frame (_process), so nothing stutters          ready_() -> bool
##   erupt()          off it goes: t = seconds since then; everything here is worked out from t alone, so a picture at t is always the same
## What there is: the column of ash (solid puffs with a depth of their own, so that they go into each other like the real thing), fire out of the
## crater and, 3 s later, out of the hill under the Keep, burning rocks with tails of smoke, the lava (one sheet over the whole island that comes up
## through the ground where it has arrived: first in the gullies, at last over everything), steam where it runs into the sea, a wave in the air.

const Look := preload("res://scripts/line/place_fortress_look.gd")
const Far := preload("res://scripts/line/place_fortress_far.gd")
const KEEP := 2.6                        # seconds until the hill opens, too
const CELL := 5.0
const X0 := -170.0
const X1 := 390.0
const Y0 := -14.0
const Y1 := 660.0

var game: Node
var t := -1.0                            # seconds since it began, < 0: not yet
var _mats: Array = []                    # everything that wants to know t
var _g: RefCounted                       # the island's ground (place_fortress_ground.gd)
var _crater := Vector3.ZERO
var _vent := Vector3.ZERO                # under the Keep
var _nx := 0
var _ny := 0
var _row := 0
var _h := PackedFloat32Array()
var _flood: MeshInstance3D
var _glow: Array = []
var _light: DirectionalLight3D
var _old: Array = []                     # the quiet smoke of before
var _bang := 0
var _rumble := 0.0
var _rng := RandomNumberGenerator.new()


func setup(g: Node) -> void:
	game = g
	_rng.seed = 1883
	visible = false
	if DisplayServer.get_name() == "headless" or not "_g" in g.level or not "far_" in g.level:
		return
	_g = g.level._g
	var v: Array = _g.plan["island"]["volcano"]
	_crater = _g.W(float(v[0]), float(v[1]), Far._on_mesh(_g, float(v[0]) + 36.0, float(v[1])) - 8.0)
	_vent = _g.W(160.0, 196.0, 44.0)
	_nx = int((X1 - X0) / CELL) + 1
	_ny = int((Y1 - Y0) / CELL) + 1
	_h.resize(_nx * _ny)
	_make_ash()
	_make_fire(_crater, 620, Vector3(16.0, 62.0, 8.0), 0.0, 9.0)
	_make_fire(_vent, 420, Vector3(11.0, 36.0, 10.0), KEEP, 4.2)
	_make_rocks(_crater, 34, 0.15, Vector2(52.0, 96.0), 64.0)
	_make_rocks(_vent, 16, KEEP + 0.1, Vector2(34.0, 58.0), 30.0)
	_make_steam()
	_make_wave()
	for e: Array in [[_crater, 900.0, 620.0, Color(1.0, 0.22, 0.05), 0.55], [_crater, 300.0, 240.0, Color(1.0, 0.42, 0.12), 0.9], [_vent, 250.0, 190.0, Color(1.0, 0.28, 0.06), 0.7]]:
		var card := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.0, 2.0)
		card.mesh = q
		var m := Look.glow(e[3]).duplicate() as ShaderMaterial
		m.set_shader_parameter("power", 0.0)
		card.material_override = m
		card.scale = Vector3(float(e[1]) * 0.5, float(e[2]) * 0.5, 1.0)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.extra_cull_margin = 900.0
		add_child(card)
		card.global_position = (e[0] as Vector3) + Vector3(0, 18.0, 0)
		_glow.append([m, float(e[4]), KEEP if e[0] == _vent else 0.0])
	_light = DirectionalLight3D.new()            # its light on everything that looks that way
	_light.light_color = Color(1.0, 0.42, 0.14)
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_light)
	var d: Vector3 = _vent - (_crater + Vector3(0, 120, 0))
	_light.look_at_from_position(Vector3.ZERO, d, Vector3.UP)


func ready_() -> bool:
	return _g == null or _flood != null


func erupt() -> void:
	while not ready_():
		_rows(40)
	t = 0.0
	visible = true
	if _g:
		for nm: String in ["Smoke"]:
			var n := game.level.far_.get_node_or_null(nm) as Node3D
			if n:
				_old.append(n)
	_tell()


func stop() -> void:
	for n in _old:
		if is_instance_valid(n):
			n.visible = true
	_old.clear()


func _process(dt: float) -> void:
	if t < 0.0:
		_rows(2)
		return
	t += dt
	_tell()
	_noise(dt)


func _tell() -> void:
	for m: ShaderMaterial in _mats:
		m.set_shader_parameter("T", t)
	for e: Array in _glow:
		var a := t - float(e[2])
		var k := 0.0 if a < 0.0 else (exp(-a * 2.2) * 1.4 + smoothstep(0.0, 0.6, a) * (0.80 + 0.14 * sin(t * 7.0) * sin(t * 2.3)))
		(e[0] as ShaderMaterial).set_shader_parameter("power", float(e[1]) * k)
	if _light:
		_light.light_energy = 2.6 * exp(-t * 1.6) + 0.95 * smoothstep(0.0, 1.0, t) * (0.88 + 0.12 * sin(t * 9.0))
	for n in _old:
		if is_instance_valid(n) and t > 0.8:
			n.visible = false


## What it sounds like: one big one, the second one from under the Keep, and then it goes on and on.
func _noise(dt: float) -> void:
	if _bang == 0:
		_bang = 1
		game.bank.play_flat("boom/blast", 4.0, 0.42)
		game.bank.play_flat("boom/distant", 8.0, 0.40)
		game._shake = maxf(game._shake, 1.0)
	elif _bang == 1 and t > KEEP:
		_bang = 2
		game.bank.play_flat("boom/blast", 2.0, 0.55)
		game._shake = maxf(game._shake, 0.9)
	_rumble -= dt
	if _rumble <= 0.0 and t > 0.6:
		_rumble = randf_range(0.7, 1.5)
		game.bank.play_flat(["boom/distant", "weather/thunder", "boom/cannon"][randi() % 3], randf_range(-9.0, -4.0), randf_range(0.35, 0.55))
		game._shake = maxf(game._shake, 0.35)


# ================================================================= the lava
func _ground(x: float, y: float) -> float:
	var h: float = Far._on_mesh(_g, x, y)
	if x > -14.0 and x < 334.0 and y > -14.0 and y < 294.0:
		h = maxf(h, _g.ground(x, y))
	return h


func _rows(n: int) -> void:
	if ready_():
		return
	for k in n:
		if _row >= _ny:
			_make_flood()
			return
		for i in _nx:
			_h[_row * _nx + i] = _ground(X0 + i * CELL, Y0 + _row * CELL)
		_row += 1


func _make_flood() -> void:
	# a terrace's edge is upright: the sheet hangs in front of it, not behind it
	var top := _h.duplicate()
	for j in range(1, _ny - 1):
		for i in range(1, _nx - 1):
			var k := j * _nx + i
			if _h[k] > -1.5:
				top[k] = maxf(_h[k], maxf(maxf(_h[k - 1], _h[k + 1]), maxf(_h[k - _nx], _h[k + _nx])) - 1.2)
	var nz := FastNoiseLite.new()
	nz.seed = 79
	nz.frequency = 0.011
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	v.resize(_nx * _ny)
	uv.resize(v.size())
	uv2.resize(v.size())
	var c := Vector2(60.0, 640.0)
	for j in _ny:
		for i in _nx:
			var k := j * _nx + i
			var x := X0 + i * CELL
			var y := Y0 + j * CELL
			# how much lower it lies than what's round it
			var sum := 0.0
			for q: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
				sum += top[clampi(j + q.y, 0, _ny - 1) * _nx + clampi(i + q.x, 0, _nx - 1)]
			var low := clampf(0.5 + (sum / 8.0 - top[k]) * 0.28, 0.0, 1.0)
			var r := Vector2(x, y).distance_to(c)
			var n := nz.get_noise_2d(x, y)
			var far := Vector2(x, y).distance_to(Vector2(160.0, 196.0))
			var keep := smoothstep(330.0, 210.0, far)          # where the fortress was, nothing is left out
			low = lerpf(low, 0.62 + 0.38 * low, keep)
			var when := minf(0.7 + r / 88.0 * (1.0 + 0.5 * n), KEEP + 0.7 + far / 21.0 * (1.0 + 0.55 * n) - 2.4 * (low - 0.5))
			v[k] = _g.W(x, y, top[k])
			uv[k] = Vector2(when, low)
			var e := Vector2(top[j * _nx + maxi(i - 1, 0)] - top[j * _nx + mini(i + 1, _nx - 1)], -(top[maxi(j - 1, 0) * _nx + i] - top[mini(j + 1, _ny - 1) * _nx + i]))
			uv2[k] = e.normalized() * clampf(e.length() * 0.25, 0.25, 1.0) if e.length() > 0.01 else Vector2(0, 0.25)
	var ix := PackedInt32Array()
	for j in _ny - 1:
		for i in _nx - 1:
			var k := j * _nx + i
			if maxf(maxf(top[k], top[k + 1]), maxf(top[k + _nx], top[k + _nx + 1])) < -2.2:          # out at sea
				continue
			ix.append_array(PackedInt32Array([k, k + _nx, k + 1, k + 1, k + _nx, k + _nx + 1]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_flood = MeshInstance3D.new()
	_flood.mesh = mesh
	_flood.material_override = _own(FLOOD)
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flood.extra_cull_margin = 20.0
	add_child(_flood)


# ================================================================= everything that flies
func _own(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	if code.contains("noise_tex"):
		m.set_shader_parameter("noise_tex", preload("res://scripts/battle/look.gd").noise_texture())
	m.set_shader_parameter("T", 0.0)
	_mats.append(m)
	return m


func _many(at: Vector3, list: Array, m: ShaderMaterial, big: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mm.mesh = q
	mm.instance_count = list.size()
	for i in list.size():
		var e: Array = list[i]                    # [INSTANCE_CUSTOM, and a second one in the turn of the transform]
		var o: Vector3 = e[1] if e.size() > 1 else Vector3.ZERO
		mm.set_instance_transform(i, Transform3D(Basis(), o))
		mm.set_instance_custom_data(i, e[0])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-big, -300, -big), Vector3(big * 2.0, big * 2.0, big * 2.0))
	add_child(mi)
	mi.global_position = at
	m.set_shader_parameter("at", at)
	return mi


func _make_ash() -> void:
	var l := []
	for i in 640:                                # the ones at the back of the row are born last
		var b := (i + _rng.randf()) / 640.0
		l.append([Color(pow(b, 1.7), _rng.randf_range(0.72, 1.28), _rng.randf(), sqrt(_rng.randf()))])
	var m := _own(ASH)
	_many(_crater, l, m, 1100.0)
	l = []
	for i in 150:                                # what rolls down the mountain instead
		l.append([Color(pow(_rng.randf(), 1.5), _rng.randf_range(0.7, 1.3), _rng.randf(), _rng.randf())])
	m = _own(ASH)
	m.set_shader_parameter("down", 1.0)
	_many(_crater, l, m, 700.0)
	l = []
	for i in 130:                                 # and the smaller one over the Keep
		l.append([Color(_rng.randf(), _rng.randf_range(0.7, 1.3), _rng.randf(), sqrt(_rng.randf()))])
	m = _own(ASH)
	m.set_shader_parameter("size", 0.30)
	m.set_shader_parameter("start", KEEP)
	_many(_vent, l, m, 500.0)


## Fire: [how far to the side, how fast up, and how much that differs] in m/s.
func _make_fire(at: Vector3, n: int, v: Vector3, start: float, size: float) -> void:
	var l := []
	for i in n:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * v.x * (1.0 if i % 4 else 2.0)
		var up := v.y * _rng.randf_range(0.35, 1.0) * (1.25 if i % 7 == 0 else 1.0)
		l.append([Color(_rng.randf(), _rng.randf_range(0.5, 1.3), _rng.randf(), 0.0), Vector3(cos(a) * r, up, sin(a) * r)])
	var m := _own(FIRE)
	m.set_shader_parameter("start", start)
	m.set_shader_parameter("size", size)
	_many(at, l, m, 700.0)


## Burning rocks, each with a tail: custom = [when, how big, its number, which piece of the tail 0..1].
func _make_rocks(at: Vector3, n: int, start: float, up: Vector2, side: float) -> void:
	var tail := []
	var head := []
	for i in n:
		var a := _rng.randf() * TAU
		if i % 2 == 0:                           # every other one comes towards the sea, where we are
			a = PI * 0.5 + _rng.randf_range(-0.7, 0.7)
		var r := side * _rng.randf_range(0.35, 1.0)
		var v := Vector3(cos(a) * r, _rng.randf_range(up.x, up.y), sin(a) * r)
		var when := _rng.randf() * (0.5 if i < n / 2 else 7.0)
		var big := _rng.randf_range(0.6, 1.3)
		head.append([Color(when, big, _rng.randf(), 0.0), v])
		for k in 22:
			tail.append([Color(when, big, _rng.randf(), (k + 1) / 22.0), v])
	var m := _own(ROCK)
	m.set_shader_parameter("start", start)
	m.set_shader_parameter("smoke", 1.0)
	_many(at, tail, m, 900.0)
	m = _own(ROCK.replace("blend_mix", "blend_add"))
	m.set_shader_parameter("start", start)
	_many(at, head, m, 900.0)


func _make_steam() -> void:
	var l := []
	var coast: Array = _g.plan["island"]["coast"]
	var pts := PackedVector2Array()
	for i in coast.size():
		var a := Vector2(coast[i][0], coast[i][1])
		var b := Vector2(coast[(i + 1) % coast.size()][0], coast[(i + 1) % coast.size()][1])
		if minf(a.y, b.y) > 210.0:
			continue
		for k in maxi(1, int(a.distance_to(b) / 9.0)):
			pts.append(a.lerp(b, (k + 0.5) / maxf(1.0, int(a.distance_to(b) / 9.0))))
	for x in range(94, 232, 7):                  # the beach
		pts.append(Vector2(x, _rng.randf_range(-5.0, 1.5)))
	for p in pts:
		var far := p.distance_to(Vector2(160.0, 196.0))
		for k in 2:
			l.append([Color(_rng.randf(), _rng.randf_range(0.45, 1.0), _rng.randf(), (KEEP + 0.7 + far / 21.0 + _rng.randf() * 2.0) / 40.0), _g.W(p.x + _rng.randf_range(-4, 4), p.y + _rng.randf_range(-4, 4), 0.3)])
	_many(Vector3.ZERO, l, _own(STEAM), 900.0)


func _make_wave() -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 64
	s.rings = 32
	var n := MeshInstance3D.new()
	n.mesh = s
	n.material_override = _own(WAVE)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 1500.0
	add_child(n)
	n.global_position = _crater


# ================================================================= how it looks
const FLOOD := """
// Lava over everything. UV = [when it gets here, how low it lies], UV2 = which way is down. It comes up through the ground where it has arrived.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float T = 0.0;
varying vec3 wp;
varying vec2 way;
varying float age;
varying float low;
void vertex() {
	age = T - UV.x;
	low = UV.y;
	way = UV2;
	float rise = smoothstep(0.0, 4.5, age);
	float thick = mix(-2.6, 3.6, low) + 2.2 * smoothstep(9.0, 24.0, age);
	VERTEX.y += mix(-5.0, thick, rise);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec4 flow(vec2 uv, float speed) {
	float a = fract(TIME * speed);
	float b = fract(TIME * speed + 0.5);
	return mix(texture(noise_tex, uv - way * a * 0.55), texture(noise_tex, uv - way * b * 0.55 + 0.37), abs(a * 2.0 - 1.0));
}
void fragment() {
	if (age < 0.0) {
		discard;
	}
	vec4 a = flow(wp.xz / 58.0 + wp.y * 0.006, 0.13);
	vec4 b = flow(wp.xz / 17.0 + wp.y * 0.02 + a.r * 0.20, 0.21);
	vec4 c = flow(wp.xz / 5.2 + b.g * 0.30, 0.30);
	float n = a.r * 0.45 + b.g * 0.35 + c.r * 0.20 + (texture(noise_tex, wp.xz / 210.0).g - 0.5) * 0.30;
	float crack = pow(1.0 - abs(b.r * 2.0 - 1.0), 5.0) * 0.75 + pow(1.0 - abs(c.g * 2.0 - 1.0), 6.0) * 0.45;
	float fresh = exp(-age * 0.30);                      // the front is the hottest
	float steep = clamp(length(way) * 1.1, 0.0, 1.0);
	float hot = smoothstep(0.68 - 0.24 * fresh - 0.08 * steep, 0.98 - 0.18 * fresh, n + crack * 0.36);
	vec3 crust = vec3(0.020, 0.013, 0.012) + vec3(0.050, 0.028, 0.024) * c.b;
	vec3 col = mix(crust + vec3(0.16, 0.009, 0.001) * (0.12 + crack + fresh), vec3(1.45, 0.20, 0.012), hot);
	col = mix(col, vec3(2.7, 0.98, 0.15), smoothstep(0.66, 1.05, hot * (0.55 + crack * 0.6 + 0.22 * fresh)));
	col += vec3(1.3, 0.30, 0.03) * exp(-age * 1.9);
	ALBEDO = col;
}
"""

const ASH := """
// The column of ash. INSTANCE_CUSTOM = [when it's born 0..1, how big, a number of its own, how far from the middle]. Each puff is solid and
// round (it writes its own depth), so they push into each other like cauliflower.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float T = 0.0;
uniform float start = 0.0;
uniform float size = 1.0;
uniform float down = 0.0;                            // 1: it rolls down the mountain
uniform vec3 to_sun = vec3(0.96, 0.10, 0.26);
varying vec3 mid;
varying float big;
varying float high;
varying float seed;
varying float young;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float a = T - start - k.x * mix(50.0, 7.0, down);
	seed = k.z;
	float an = k.z * 6.2832 * 7.0;
	vec3 o;
	if (down > 0.5) {
		an = 1.5708 + (k.z * 2.0 - 1.0) * 1.9;             // on our side of it
		float r = 30.0 + 250.0 * (1.0 - exp(-max(a, 0.0) / 4.5)) * (0.55 + 0.45 * k.w);
		o = vec3(cos(an) * r, 255.0 * pow(max(1.0 - r / 430.0, 0.0), 1.7) - 208.0, sin(an) * r);
		big = mix(13.0, 40.0, clamp(r / 250.0, 0.0, 1.0)) * k.y;
		high = o.y + 60.0;
	} else {
		float h = 640.0 * (1.0 - exp(-max(a, 0.0) / 6.5));
		float top = smoothstep(330.0, 620.0, h);
		float r = (15.0 + h * 0.15 + 250.0 * top * top) * k.w;
		float sway = sin(h * 0.012 + k.z * 9.0) * 12.0;
		o = vec3(cos(an) * r + sway + h * 0.16, h * mix(1.0, 0.84 + 0.24 * (1.0 - k.w), top), sin(an) * r + sway * 0.6);
		big = mix(21.0, 92.0, pow(clamp(h / 620.0, 0.0, 1.0), 0.75)) * k.y;
		high = h;
	}
	o *= size;
	big *= size * smoothstep(0.0, 0.9, a);
	young = exp(-max(a, 0.0) * 0.95);
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + o, 1.0);
	mid = v.xyz;
	v.xy += VERTEX.xy * big * 1.12;
	VERTEX = a < 0.0 ? vec3(0.0, 0.0, 10.0) : v.xyz;
	high *= size;
}
void fragment() {
	vec2 c = (UV * 2.0 - 1.0) * 1.12;
	c.y = -c.y;
	float turn = T * 0.045 * (seed > 0.5 ? 1.0 : -1.0) + seed * 40.0;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * c;
	vec4 n1 = texture(noise_tex, q * 0.19 + seed * 5.0);
	vec4 n2 = texture(noise_tex, q * 0.52 + seed * 3.0);
	float lump = n1.r * 0.62 + n2.g * 0.38;
	float r = length(c) + (lump - 0.5) * 0.62;
	if (r > 0.90) {
		discard;
	}
	float z = sqrt(max(0.0, 1.0 - r * r));
	vec3 n = normalize(vec3(c + (vec2(n1.g, n2.r) - 0.5) * 1.5, z * 0.9 + 0.10));
	vec3 sun = normalize((VIEW_MATRIX * vec4(to_sun, 0.0)).xyz);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float lit = smoothstep(-0.25, 0.95, dot(n, sun));
	float dark = smoothstep(0.25, 0.75, lump);                // in the folds
	vec3 col = mix(vec3(0.030, 0.026, 0.030), vec3(0.085, 0.072, 0.078), dark) * (0.75 + 0.45 * dot(n, up));
	col += vec3(0.50, 0.245, 0.150) * lit * mix(0.45, 1.0, dark);
	float fire = exp(-high / (74.0 * size)) * (1.0 - down * 0.72);
	col += vec3(1.9, 0.27, 0.02) * fire * (0.35 + 0.65 * smoothstep(0.62, 0.30, lump)) * (0.55 - 0.45 * dot(n, up));
	col += vec3(1.9, 0.42, 0.05) * young * smoothstep(0.52, 0.25, lump) * (1.0 - 0.75 * down);
	ALBEDO = col;
	vec4 clip = PROJECTION_MATRIX * vec4(mid + vec3(c * big, z * big * 0.85), 1.0);
	DEPTH = clip.z / clip.w;
}
"""

const FIRE := """
// Fire thrown up, again and again. INSTANCE_CUSTOM = [when in its round, how big, a number of its own]; where the piece stands = how fast it goes.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float T = 0.0;
uniform float start = 0.0;
uniform float size = 6.0;
uniform vec3 at = vec3(0.0);
varying float heat;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
		vec3 v0 = (MODEL_MATRIX[3].xyz - at);
	float burst = 1.0 + 0.65 * exp(-max(T - start, 0.0) * 0.45) + 0.16 * sin(T * 1.7 + k.z * 2.0);
	v0 *= burst;
	float life = max(2.0 * v0.y / 9.8, 1.2) * 0.92;
	float a = T - start - k.x * life;
	float s = mod(max(a, 0.0), life);
	vec3 p = at + v0 * s - vec3(0.0, 4.9 * s * s, 0.0);
	vec3 v = v0 - vec3(0.0, 9.8 * s, 0.0);
	vec4 o = VIEW_MATRIX * vec4(p, 1.0);
	vec2 d = (VIEW_MATRIX * vec4(v, 0.0)).xy;
	float fast = length(d);
	d = fast > 0.01 ? d / fast : vec2(0.0, 1.0);
	float w = size * k.y * mix(1.0, 0.30, s / life);
	o.xy += vec2(-d.y, d.x) * VERTEX.x * w * 0.5 + d * VERTEX.y * w * (0.7 + fast * 0.022);
	heat = 1.0 - s / life;
	VERTEX = a < 0.0 ? vec3(0.0, 0.0, 10.0) : o.xyz;
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = max(0.0, 1.0 - dot(c, c));
	vec3 col = mix(vec3(0.9, 0.06, 0.003), vec3(2.6, 0.70, 0.09), heat * heat + 0.25 * r);
	ALBEDO = col * r * r * (0.35 + 0.65 * heat);
}
"""

const ROCK := """
// Burning rocks and the smoke behind them. INSTANCE_CUSTOM = [when, how big, a number of its own, which piece of the tail (0 = the rock)].
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float T = 0.0;
uniform float start = 0.0;
uniform float smoke = 0.0;
uniform vec3 at = vec3(0.0);
varying float old;
varying float seed;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	seed = k.z;
	float a = T - start - k.x;
	float lag = k.w * 2.4;
	float s = a - lag;
	vec3 p = at + (MODEL_MATRIX[3].xyz - at) * s - vec3(0.0, 4.9 * s * s, 0.0);
	float land = ((MODEL_MATRIX[3].xyz - at).y + sqrt((MODEL_MATRIX[3].xyz - at).y * (MODEL_MATRIX[3].xyz - at).y + 19.6 * 190.0)) / 9.8;       // and there it's gone
	p += vec3(1.5, 1.6, 0.5) * lag * smoke + (vec3(fract(k.z * 91.0), fract(k.z * 57.0), fract(k.z * 33.0)) - 0.5) * lag * 2.2;
	old = k.w;
	float w = k.y * (smoke > 0.5 ? mix(1.6, 8.5, sqrt(k.w)) : 4.2);
	vec4 o = VIEW_MATRIX * vec4(p, 1.0);
	o.xy += VERTEX.xy * w;
	bool gone = s < 0.0 || s > land || (smoke < 0.5 && a > land);
	VERTEX = gone ? vec3(0.0, 0.0, 10.0) : o.xyz;
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	if (smoke > 0.5) {
		float n = texture(noise_tex, UV * 0.4 + seed * 9.0).r;
		float a = smoothstep(1.0, 0.2, length(c) + (n - 0.5) * 0.9);
		float fire = exp(-old * 7.0);
		ALBEDO = mix(vec3(0.070, 0.058, 0.060) + vec3(0.16, 0.08, 0.05) * n, vec3(2.4, 0.50, 0.05), fire);
		ALPHA = a * mix(0.85, 0.0, pow(old, 1.4));
	} else {
		float r = max(0.0, 1.0 - dot(c, c));
		ALBEDO = vec3(3.6, 1.05, 0.16) * r * r * r;
	}
}
"""

const STEAM := """
// White steam where the lava runs into the sea. INSTANCE_CUSTOM = [when in its round, how big, a number of its own, from when on / 40].
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 at = vec3(0.0);
uniform float T = 0.0;
varying float a;
varying float seed;
varying float low;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float since = T - k.w * 40.0;
	float t = fract(T * (0.10 + 0.05 * k.z) + k.x);
	seed = k.z;
	float w = k.y * mix(3.0, 15.0, sqrt(t));
	vec3 o = at + (MODEL_MATRIX[3].xyz - at) + vec3(13.0 * t * t, 34.0 * t, 5.0 * t * t) * k.y;
	vec4 v = VIEW_MATRIX * vec4(o, 1.0);
	float r = k.z * 30.0 + t;
	v.xy += mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy * w;
	a = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.35, 1.0, t)) * smoothstep(0.0, 2.5, since);
	low = 1.0 - t;
	VERTEX = since < 0.0 ? vec3(0.0, 0.0, 10.0) : v.xyz;
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float n = texture(noise_tex, UV * 0.36 + seed * 7.0).r * 0.65 + texture(noise_tex, UV * 1.0 + seed * 3.0).g * 0.35;
	float r = smoothstep(1.0, 0.15, length(c) + (n - 0.5) * 1.0);
	ALBEDO = (vec3(0.74, 0.55, 0.50) + vec3(0.9, 0.24, 0.03) * low * low * low) * (0.62 + 0.62 * n);
	ALPHA = clamp(r * a * 0.40, 0.0, 0.9);
}
"""

const WAVE := """
// The wave in the air: a thin shell that's there for a moment.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float T = 0.0;
varying vec3 look;
void vertex() {
	float r = 30.0 + 560.0 * (1.0 - exp(-max(T, 0.0) * 0.85));
	VERTEX *= r;
}
void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 5.0);
	float k = smoothstep(0.0, 0.12, T) * exp(-T * 1.5);
	ALBEDO = vec3(0.85, 0.62, 0.50) * edge * k * 0.42;
}
"""
