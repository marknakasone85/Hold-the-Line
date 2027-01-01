extends Node3D
## How the hundreds look (horde.gd says where each one is). They are Scorn's real soldiers, the same body, cloth and gun as everybody else
## (soldier_model.gd), only moved by the graphics card: what every bone does while they run, shoot and fall is worked out once and kept in a small
## picture, and the shader bends each one by his own clock. So nobody runs in step, and 500 of them cost about as much as a few trees.
##   get_ready(host)                      makes all of it (a second: while the level loads)
##   setup(most)                          most: how many there can be
##   begin(cam)                           a new frame, seen from there
##   show_one(i, kind, clip, t0, rate, at) one of them: clip "run" "shoot" "kneel" "ready" "fly" "fall0".."fall2" "out", t0 = when it began
##   done(now)                            that was all of them
## (2027-01-01, the owner: "a lot of those soldiers aren't rendered well": before, they were the roughest far-away shape in plain grey, 20 in step.)

const Soldiers := preload("res://scripts/line/soldier_model.gd")
const Mats := preload("res://scripts/line/soldier_mats.gd")
const R := preload("res://scripts/line/soldier_rig.gd")
const Models := preload("res://scripts/battle/models.gd")

## [class, look, seed (face and size), gun]
const KINDS := [["assault", "scorn", 0, "rifle"], ["assault", "scorn", 1, "rifle"], ["engineer", "scorn", 2, "carbine"], ["assault", "scorn", 3, "rifle"], ["heavy", "scorn", 0, "lmg"], ["heavy", "scorn:armor", 1, "lmg"], ["scout", "scorn", 3, "sniper"]]
const FPS := 30.0
const PACE := 3.9                     # metres a second their run is made for
const FAR := [13.0, 40.0]             # from here on the simpler shape will do (metres, through a normal lens)
## clip: [first picture, how many, does it go round]
const CLIPS := {"run": [0, 24, true], "shoot": [24, 12, true], "kneel": [36, 12, true], "ready": [48, 2, true], "fly": [50, 24, false], "fall0": [74, 34, false], "fall1": [108, 34, false], "fall2": [142, 34, false], "out": [176, 32, false]}
const FRAMES := 208

static var _made: Array = []          # for every kind: {"mesh": [near, middle, far], "mat", "tris"}

var _mm: Array = []                   # [kind][how near] -> MultiMesh
var _buf: Array = []                  # the same -> PackedFloat32Array
var _n: Array = []
var _eye := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _wide := 0.5
var _zoom := 1.0
var drawn := 0


## Everything about them is worked out once (about a second): while the level loads, not when the mountain opens.
static func get_ready(host: Node) -> void:
	if _made.is_empty() and DisplayServer.get_name() != "headless":
		for k in KINDS:
			_made.append(_make(k, host))
		for id in ["mbt", "light_tank"]:          # (the tanks behind them: horde.gd)
			Models.build_vehicle(id, 0, "black").free()


func setup(most: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_ready(self)
	for k in KINDS.size():
		var row := []
		var bufs := []
		for l in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = _made[k]["mesh"][l]
			mm.instance_count = most
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.name = "K%d_%d" % [k, l]
			mi.multimesh = mm
			mi.material_override = _made[k]["mat"]
			mi.layers = 4                         # (as all soldiers: no tyre marks and stains on them)
			mi.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
			if l == 2:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
			row.append(mm)
			var b := PackedFloat32Array()
			b.resize(most * 20)
			bufs.append(b)
		_mm.append(row)
		_buf.append(bufs)
		_n.append([0, 0, 0])


func begin(cam: Camera3D) -> void:
	for n in _n:
		n[0] = 0
		n[1] = 0
		n[2] = 0
	drawn = 0
	_eye = cam.global_position
	_fwd = -cam.global_basis.z
	var half := deg_to_rad(cam.fov) * 0.5
	_zoom = tan(half) / tan(deg_to_rad(37.5))               # through a sight everybody is nearer
	_wide = cos(minf(atan(tan(half) * 2.05) + 0.06, 1.5))          # (to the corners of a wide screen)


func show_one(kind: int, clip: Array, t0: float, rate: float, at: Transform3D, shade: float) -> void:
	if _mm.is_empty():
		return
	var to := at.origin + Vector3(0, 0.9, 0) - _eye
	var d := to.length()
	if d > 12.0 and to.dot(_fwd) < d * _wide - 2.5:
		return
	d *= _zoom
	var l := 0 if d < FAR[0] else 1 if d < FAR[1] else 2
	var b: PackedFloat32Array = _buf[kind][l]
	var j: int = _n[kind][l]
	_n[kind][l] = j + 1
	drawn += 1
	j *= 20
	var x := at.basis.x
	var y := at.basis.y
	var z := at.basis.z
	var o := at.origin
	b[j] = x.x
	b[j + 1] = y.x
	b[j + 2] = z.x
	b[j + 3] = o.x
	b[j + 4] = x.y
	b[j + 5] = y.y
	b[j + 6] = z.y
	b[j + 7] = o.y
	b[j + 8] = x.z
	b[j + 9] = y.z
	b[j + 10] = z.z
	b[j + 11] = o.z
	b[j + 12] = shade
	b[j + 13] = shade
	b[j + 14] = shade
	b[j + 15] = 1.0
	b[j + 16] = float(clip[0])
	b[j + 17] = float(clip[1]) if clip[2] else -float(clip[1])
	b[j + 18] = t0
	b[j + 19] = FPS * rate
	_buf[kind][l] = b


func done(now: float) -> void:
	for k in _mm.size():
		(_made[k]["mat"] as ShaderMaterial).set_shader_parameter("now", now)
		for l in 3:
			var mm: MultiMesh = _mm[k][l]
			if _n[k][l] > 0:
				mm.buffer = _buf[k][l]
			mm.visible_instance_count = _n[k][l]


# ================================================================= made once
static func _make(k: Array, host: Node) -> Dictionary:
	# He has to be in the scene while his moves are written down: a skeleton that isn't doesn't move its bones. (Until 2027-01-01 the whole army
	# glided along in one frozen pose because of that.)
	var man: Node3D = Soldiers.build(k[0], 0, k[1], k[2])
	man.visible = false
	host.add_child(man)
	var sk: Skeleton3D = man.get_node("Skeleton")
	var size: float = sk.scale.x
	var bind := R.bind_pose()
	var inv: Array[Transform3D] = []
	for i in R.COUNT:
		inv.append(bind[i].affine_inverse())
	inv[R.HOLD] = Transform3D.IDENTITY            # (nothing of the body hangs on those two: the gun in the hands, the gun on the back)
	inv[R.SLING] = Transform3D.IDENTITY
	# ---- every bone, every picture
	var img := PackedFloat32Array()
	img.resize(R.COUNT * 3 * 4 * FRAMES)
	var big := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	var wrong := [0]
	var keep := func(sk_: Skeleton3D, f: int) -> void:
		var o := f * R.COUNT * 12
		for b in R.COUNT:
			var m: Transform3D = big * sk_.get_bone_global_pose(b) * inv[b]
			if not m.is_finite() or m.origin.length() > 6.0:
				wrong[0] += 1
				m = big * sk_.get_bone_global_pose(maxi(0, R.PARENT[b])) * inv[maxi(0, R.PARENT[b])]
			var x := m.basis.x
			var y := m.basis.y
			var z := m.basis.z
			img[o] = x.x
			img[o + 1] = y.x
			img[o + 2] = z.x
			img[o + 3] = m.origin.x
			img[o + 4] = x.y
			img[o + 5] = y.y
			img[o + 6] = z.y
			img[o + 7] = m.origin.y
			img[o + 8] = x.z
			img[o + 9] = y.z
			img[o + 10] = z.z
			img[o + 11] = m.origin.z
			o += 12
	var gun: String = k[3]
	var run := {"speed": PACE, "move": Vector2(0, 1), "aim": 0.0, "weapon": gun, "sprint": true}
	var warm := func(who: Node3D, st: Dictionary, secs: float) -> void:
		for i in int(secs * 30.0):
			Soldiers.animate(who, st, 1.0 / 30.0)
	warm.call(man, run, 1.6)
	var round_ := 1.0 / (0.70 + 0.172 * PACE)          # one stride, left and right (soldier_move.gd "the gait")
	for f in int(CLIPS["run"][1]):
		keep.call(sk, int(CLIPS["run"][0]) + f)
		for i in 2:
			Soldiers.animate(man, run, round_ / CLIPS["run"][1] * 0.5)
	for q in [["shoot", 0.0], ["kneel", 1.0]]:
		var st := {"speed": 0.0, "aim": 1.0, "weapon": gun, "crouch": q[1]}
		warm.call(man, st, 1.2)
		for f in int(CLIPS[q[0]][1]):
			st["firing"] = f % 4 == 0
			Soldiers.animate(man, st, 1.0 / 30.0)
			keep.call(sk, int(CLIPS[q[0]][0]) + f)
	warm.call(man, {"speed": 0.0, "aim": 0.7, "weapon": gun}, 1.2)
	for f in int(CLIPS["ready"][1]):
		keep.call(sk, int(CLIPS["ready"][0]) + f)
	warm.call(man, {"flying": true}, 0.2)
	for f in int(CLIPS["fly"][1]):
		Soldiers.animate(man, {"flying": true}, 1.0 / 30.0)
		keep.call(sk, int(CLIPS["fly"][0]) + f)
	for q in [["fall0", 1, false], ["fall1", 2, false], ["fall2", 0, false], ["out", 0, true]]:          # forward, to the right, backwards; FAMILY: he sits down
		man.free()
		man = Soldiers.build(k[0], 0, k[1], k[2])
		man.visible = false
		host.add_child(man)
		sk = man.get_node("Skeleton")
		warm.call(man, run, 1.0)
		var st := {"dead": true, "seed": q[1], "gentle": q[2], "weapon": gun}
		for f in int(CLIPS[q[0]][1]):
			Soldiers.animate(man, st, 1.0 / 30.0)
			keep.call(sk, int(CLIPS[q[0]][0]) + f)
	var tex := ImageTexture.create_from_image(Image.create_from_data(R.COUNT * 3, FRAMES, false, Image.FORMAT_RGBAF, img.to_byte_array()))
	if wrong[0] > 0:
		print("HORDE %s: %d bones out of place" % [k[1], wrong[0]])
	# ---- the body with its gun, in three levels of detail
	man.free()
	man = Soldiers.build(k[0], 0, k[1], k[2])
	var body := man.get_node("Skeleton/Mesh") as MeshInstance3D
	var hand := man.get_node("Skeleton/Gun") as MeshInstance3D
	var back := man.get_node("Skeleton/Slung") as MeshInstance3D
	var meshes := []
	var tris := []
	for l in 3:
		var parts := [_part(body.mesh, l, -1), _part(hand.mesh, l, R.HOLD)]
		if back.visible and back.mesh and l < 2:
			parts.append(_part(back.mesh, l, R.SLING))
		var m := _join(parts)
		meshes.append(m)
		tris.append(m.surface_get_array_index_len(0) / 3)
	var mat := Mats.of("scorn", 0).duplicate() as ShaderMaterial
	mat.shader = _shader()
	mat.set_shader_parameter("bones", tex)
	mat.set_shader_parameter("dim", 0.85)          # (a little lighter than one alone: you see them from far away, at dusk)
	man.free()
	return {"mesh": meshes, "mat": mat, "tris": tris}


static var _sh: Shader

## The soldiers' own shader, with the bones read from the picture.
static func _shader() -> Shader:
	if _sh == null:
		_sh = Shader.new()
		var code: String = Mats.SRC
		code = code.replace("instance uniform vec2 gaze = vec2(0.0);       // where the eyes look, in iris widths", "const vec2 gaze = vec2(0.0);\nuniform sampler2D bones : filter_nearest, repeat_disable;\nuniform float now = 0.0;")
		code = code.replace("""void vertex() {
	opos = CUSTOM1.xyz;
	mat = CUSTOM0;
}""", """void add(inout vec4 a, inout vec4 b, inout vec4 c, int bone, int row, float w) {
	a += texelFetch(bones, ivec2(bone * 3, row), 0) * w;
	b += texelFetch(bones, ivec2(bone * 3 + 1, row), 0) * w;
	c += texelFetch(bones, ivec2(bone * 3 + 2, row), 0) * w;
}

void vertex() {
	opos = CUSTOM1.xyz;
	mat = CUSTOM0;
	float many = abs(INSTANCE_CUSTOM.y);
	float f = max(now - INSTANCE_CUSTOM.z, 0.0) * INSTANCE_CUSTOM.w;
	bool again = INSTANCE_CUSTOM.y > 0.0;
	f = again ? mod(f, many) : min(f, many - 1.001);
	int p = int(f);
	int q = again && p + 1 >= int(many) ? 0 : p + 1;
	float k = f - float(p);
	int first = int(INSTANCE_CUSTOM.x + 0.5);
	ivec4 b = ivec4(CUSTOM2 * 255.0 + 0.5);
	vec4 w = CUSTOM3 / max(dot(CUSTOM3, vec4(1.0)), 0.001);
	vec4 x = vec4(0.0);
	vec4 y = vec4(0.0);
	vec4 z = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		if (w[i] > 0.004) {
			add(x, y, z, b[i], first + p, w[i] * (1.0 - k));
			add(x, y, z, b[i], first + q, w[i] * k);
		}
	}
	vec4 v = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(x, v), dot(y, v), dot(z, v));
	NORMAL = normalize(vec3(dot(x.xyz, NORMAL), dot(y.xyz, NORMAL), dot(z.xyz, NORMAL)));
	TANGENT = normalize(vec3(dot(x.xyz, TANGENT), dot(y.xyz, TANGENT), dot(z.xyz, TANGENT)));
	BINORMAL = normalize(vec3(dot(x.xyz, BINORMAL), dot(y.xyz, BINORMAL), dot(z.xyz, BINORMAL)));
}""")
		_sh.code = code
	return _sh


## One mesh at one level of detail, only the corners it uses. bone: everything hangs on that one (-1: as the mesh says).
static func _part(mesh: ArrayMesh, level: int, bone: int) -> Dictionary:
	var a := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var lods: Array = RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", [])
	if level > 0 and not lods.is_empty():
		var raw: PackedByteArray = lods[mini(level, lods.size()) - 1]["index_data"]
		var wide := vs.size() > 65535
		idx = raw.to_int32_array() if wide else PackedInt32Array()
		if not wide:
			idx.resize(raw.size() / 2)
			for i in idx.size():
				idx[i] = raw.decode_u16(i * 2)
	var per := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vs.size()
	var map := PackedInt32Array()
	map.resize(vs.size())
	map.fill(-1)
	var use := PackedInt32Array()
	var out := PackedInt32Array()
	out.resize(idx.size())
	for i in idx.size():
		var v := idx[i]
		if map[v] < 0:
			map[v] = use.size()
			use.append(v)
		out[i] = map[v]
	return {"a": a, "use": use, "idx": out, "per": per, "bone": bone}


static func _join(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var x0 := PackedByteArray()
	var x1 := PackedFloat32Array()
	var x2 := PackedByteArray()
	var x3 := PackedByteArray()
	var ix := PackedInt32Array()
	for p in parts:
		var a: Array = p["a"]
		var base := v.size()
		var per: int = p["per"]
		for i: int in p["idx"]:
			ix.append(base + i)
		for i: int in p["use"]:
			v.append(a[Mesh.ARRAY_VERTEX][i])
			n.append(a[Mesh.ARRAY_NORMAL][i])
			for q in 4:
				tg.append(a[Mesh.ARRAY_TANGENT][i * 4 + q])
				x0.append(a[Mesh.ARRAY_CUSTOM0][i * 4 + q])
			for q in 3:
				x1.append(a[Mesh.ARRAY_CUSTOM1][i * 3 + q])
			c.append(a[Mesh.ARRAY_COLOR][i])
			uv.append(a[Mesh.ARRAY_TEX_UV][i])
			for q in 4:
				if int(p["bone"]) >= 0:
					x2.append(int(p["bone"]) if q == 0 else 0)
					x3.append(255 if q == 0 else 0)
				else:
					x2.append(a[Mesh.ARRAY_BONES][i * per + q])
					x3.append(clampi(roundi(float(a[Mesh.ARRAY_WEIGHTS][i * per + q]) * 255.0), 0, 255))
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = n
	o[Mesh.ARRAY_TANGENT] = tg
	o[Mesh.ARRAY_COLOR] = c
	o[Mesh.ARRAY_TEX_UV] = uv
	o[Mesh.ARRAY_CUSTOM0] = x0
	o[Mesh.ARRAY_CUSTOM1] = x1
	o[Mesh.ARRAY_CUSTOM2] = x2
	o[Mesh.ARRAY_CUSTOM3] = x3
	o[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {},
		(Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		| (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT))
	return m
