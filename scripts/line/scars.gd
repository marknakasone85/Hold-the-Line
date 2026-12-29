extends MultiMeshInstance3D
## What bullets leave behind (the owner, 2026-12-29: "more realistic bullet holes... they should leave some hole or something on what they
## hit, dents, etc"). Stone and plaster chip and crack, thin metal gets a clean hole with bare metal round it, armour only a dent and a smear,
## wood splinters along the grain, sandbags trickle, sand and earth get a small crater, snow a deep blue one, ice a white star.
## A shot from the side leaves a groove. They stay for the whole level; the oldest are used again.
## All of them are one mesh, drawn once, as the boot prints are (prints.gd): a flat box round each, and whatever is drawn inside it gets the
## mark. So it fits every wall and every light, and when the wall goes, its holes are gone, too. What moves carries its own (`_on_body`).
##   hit(body, p, n, dir, dmg, surface)      from shots.gd            shrapnel(p, r)      round an explosion
## Pictures: scripts/dev/scars_show.gd. What they cost: gfx_bench.gd --what=scars.

enum { STONE, METAL, ARMOUR, WOOD, EARTH, SNOW, ICE, BAG }
const KIND := {"stone": STONE, "concrete": STONE, "paving": STONE, "rock": STONE, "plaster": STONE, "asphalt": STONE, "brick": STONE, "glass": ICE, "ice": ICE, "metal": METAL, "treads": METAL, "wood": WOOD,
	"sand": EARTH, "gravel": EARTH, "grass": EARTH, "mud": EARTH, "scrub": EARTH, "dirt": EARTH, "snow": SNOW, "cloth": BAG}
const NOT := ["water", "none"]
## Half the width of the whole mark for a rifle bullet, in metres (the hole itself is about a sixth of it).
const WIDE := [0.080, 0.052, 0.066, 0.075, 0.100, 0.085, 0.150, 0.080]
const MOST_ON_BODY := 36           # a car's own ones
const CODE := """
shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, cull_front;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nz : filter_linear_mipmap, repeat_enable;
uniform vec3 sun = vec3(0.4, 0.8, 0.4);
//BODY instance uniform vec4 own = vec4(0.0);
varying flat vec4 c;                   // x kind, y seed, z half its width, w how far it's stretched along z
varying flat vec3 bx;
varying flat vec3 by;
varying flat vec3 bz;
varying flat vec3 mid;
varying flat vec2 lit;
varying flat float px;                 // a pixel, measured in marks
void vertex() {
	c = INSTANCE_CUSTOM;
	//BODY c = own;
	bx = normalize(MODEL_MATRIX[0].xyz);
	by = normalize(MODEL_MATRIX[1].xyz);
	bz = normalize(MODEL_MATRIX[2].xyz);
	mid = MODEL_MATRIX[3].xyz;
	// which way the light comes across it: the sun, or from above where the sun doesn't get
	vec3 l = mix(vec3(0.15, 0.9, 0.1), sun, smoothstep(-0.05, 0.25, dot(by, sun)));
	vec2 s = vec2(dot(bx, l), dot(bz, l));
	lit = s / max(length(s), 0.05) * clamp(length(s) * 1.7, 0.35, 1.0);
	float far = max(0.05, distance(CAMERA_POSITION_WORLD, mid));
	px = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) / max(c.z, 0.001);
	bool behind = dot(CAMERA_POSITION_WORLD - mid, by) < -0.02;          // from the other side: only what's thin has been shot through
	if (c.z <= 0.0 || px > 1.3 || behind && c.x != 1.0 && c.x != 3.0) { VERTEX = vec3(0.0); }
}
float n1(vec2 p) { return texture(nz, p + c.y * vec2(7.31, 3.77)).r * 2.0 - 1.0; }
float n2(vec2 p) { return texture(nz, p * 1.35 + c.y * vec2(1.93, 5.21)).g * 2.0 - 1.0; }
float edge(float r, float at, float soft) { return 1.0 - smoothstep(at - soft - px * 0.5, at + soft + px * 0.5, r); }
// thin lines from the middle outwards: how near the nearest of them is
float cracks(vec2 q, int many, float long_) {
	float m = 0.0;
	float r = length(q);
	for (int i = 0; i < many; i++) {
		float a = 6.2832 * (float(i) + 0.75 * fract(c.y * (17.0 + float(i) * 5.3))) / float(many);
		vec2 d = vec2(cos(a), sin(a));
		float along = dot(q, d);
		float off = abs(q.x * d.y - q.y * d.x + (c.x > 5.5 ? 0.035 : 0.09) * n1(q * 0.35 + float(i) * 0.31) * r);
		float l = long_ * (0.55 + 0.45 * fract(c.y * (31.0 + float(i) * 11.7)));
		m = max(m, step(0.0, along) * (1.0 - smoothstep(0.008, 0.022 + px * 0.7, off)) * (1.0 - smoothstep(l * 0.6, l, r)));
	}
	return m;
}
// how high it is there (0 = the wall as it was); what: x the hole, y the raw stuff that shows, z dirt and scratches
float shape(vec2 q, out vec3 what) {
	int k = int(c.x + 0.5);
	float r = length(q);
	float a = n1(q * 0.30);
	float f = n2(q * 0.55);
	what = vec3(0.0);
	if (k == 0) {                      // chipped: a flat, ragged bowl with a hole in it
		float rr = r * (1.0 + 0.50 * a) + 0.055 * f;
		float bowl = edge(rr, 0.52, 0.035);
		float in_ = edge(rr, 0.36, 0.10);
		float hole = edge(r * (1.0 + 0.35 * f), 0.155, 0.03);
		what = vec3(hole, bowl, edge(r + 0.25 * a, 0.72, 0.25));
		return -0.30 * bowl - 0.35 * in_ - 0.7 * hole + 0.10 * f * bowl;
	}
	if (k == 1) {                      // a clean hole, its rim turned in, the paint gone round it
		float hole = edge(r * (1.0 + 0.10 * a), 0.200, 0.02);
		float bare = edge(r * (1.0 + 0.42 * a) + 0.05 * f, 0.36, 0.02);
		what = vec3(hole, bare, edge(r + 0.2 * a, 0.62, 0.2));
		return -0.75 * edge(r, 0.40, 0.38) + 0.32 * exp(-pow((r - 0.255) / 0.055, 2.0)) - 0.6 * hole;
	}
	if (k == 2) {                      // it didn't get through: a dent, and lead smeared over it
		float star = r * (1.0 + 0.30 * sin(atan(q.y, q.x) * 5.0 + c.y * 20.0 + 3.0 * a) + 0.45 * f);
		what = vec3(0.38 * edge(r, 0.16, 0.10), edge(star, 0.34, 0.06), edge(r + 0.3 * a, 0.70, 0.3));
		return -0.95 * edge(r, 0.42, 0.40) + 0.10 * f * edge(r, 0.40, 0.1);
	}
	if (k == 3) {                      // splinters, along the grain
		vec2 g = vec2(q.x * 2.1, q.y * 0.86);
		float fib = n1(vec2(q.x * 1.25, q.y * 0.10)) + 0.5 * n2(vec2(q.x * 0.9, q.y * 0.07));
		float rr = length(g) * (1.0 + 0.55 * fib);
		float torn = edge(rr, 0.60, 0.05);
		float hole = edge(length(vec2(q.x * 1.25, q.y * 0.85)) * (1.0 + 0.3 * f), 0.150, 0.03);
		float split = (1.0 - smoothstep(0.010, 0.026 + px * 0.6, abs(q.x + 0.05 * n1(vec2(0.3, q.y * 0.22))))) * edge(abs(q.y + 0.1 * a), 0.80, 0.20);
		what = vec3(max(hole, 0.55 * split), torn, 0.0);
		return -0.35 * torn - 0.65 * hole + 0.30 * fib * torn;
	}
	if (k == 4 || k == 5) {            // a small crater, thrown up at the edge
		float rr = r * (1.0 + 0.30 * a) + 0.05 * f;
		float wide = k == 5 ? 0.34 : 0.44;
		float bowl = 1.0 - smoothstep(0.0, wide, rr);
		what = vec3(edge(rr, k == 5 ? 0.17 : 0.12, 0.09) * (k == 5 ? 0.75 : 0.60), bowl, edge(rr + 0.22 * f, 0.72, 0.22));
		return -1.0 * bowl + 0.42 * exp(-pow((rr - wide * 1.18) / 0.13, 2.0)) + 0.12 * f * what.z;
	}
	if (k == 6) {                      // a white star
		float crush = edge(r * (1.0 + 0.4 * f), 0.13, 0.05);
		float web = cracks(q, 9, 1.0);
		float ring = (1.0 - smoothstep(0.006, 0.020 + px, abs(r * (1.0 + 0.30 * a + 0.05 * sin(atan(q.y, q.x) * 9.0)) - 0.33))) * smoothstep(-0.05, 0.15, n1(q * 0.5 + 0.4));
		what = vec3(0.7 * edge(r, 0.045, 0.015), max(crush, max(web, 0.8 * ring)), edge(r, 0.42, 0.35));
		return -0.3 * crush;
	}
	// cloth: a frayed little hole, and what's inside runs out of it (down = +y)
	float hole = edge(r * (1.0 + 0.5 * f), 0.150, 0.04);
	float thin = 0.045 + 0.05 * abs(n1(vec2(0.1, q.y * 0.35)));
	float run = edge(abs(q.x + 0.10 * n1(vec2(0.6, q.y * 0.3))), thin, 0.03) * smoothstep(0.08, 0.2, q.y) * (1.0 - smoothstep(0.35, 0.92, q.y + 0.25 * f)) * 0.8;
	vec2 pull = vec2(abs(q.x), q.y);      // the cloth is drawn towards the hole
	float fold = (0.5 + 0.5 * sin(atan(pull.y, pull.x) * 6.0 + c.y * 9.0)) * edge(r, 0.34, 0.24);
	what = vec3(hole, run, 0.5 * edge(r + 0.2 * f, 0.22, 0.10));
	return -0.55 * edge(r, 0.30, 0.26) + 0.16 * fold + 0.10 * run;
}
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz - mid;
	vec2 q = vec2(dot(w, bx), dot(w, bz) / c.w) / c.z;
	if (dot(q, q) > 1.0 || abs(dot(w, by)) > abs(length(MODEL_MATRIX[1].xyz)) * 0.5) { discard; }
	int k = int(c.x + 0.5);
	vec3 is_;
	vec3 o;
	float h = shape(q, is_);
	float e = max(0.045, px * 0.8);
	vec2 g = vec2(shape(q + vec2(e, 0.0), o) - h, shape(q + vec2(0.0, e), o) - h) / e;
	float slope = -clamp(dot(g, lit) * (k == 5 ? 0.15 : 0.20), -0.62, 0.62);          // what faces the light is bright, the side of a hole towards it lies in shadow
	float grain = n2(q * 1.4);
	vec3 raw = vec3(1.0);
	float dirt = 1.0;
	if (k == 0) { raw = vec3(1.05, 1.03, 0.99) * (1.0 + 0.26 * grain); dirt = 0.88; }
	else if (k == 1) { raw = vec3(2.10, 2.15, 2.25) * (1.0 + 0.18 * grain); dirt = 0.80; }
	else if (k == 2) { raw = vec3(1.75, 1.80, 1.90) * (1.0 + 0.40 * grain); dirt = 0.78; }
	else if (k == 3) { raw = vec3(1.62, 1.42, 1.12) * (1.0 + 0.30 * n1(vec2(q.x * 2.4, q.y * 0.12))); }
	else if (k == 4) { raw = vec3(0.76, 0.73, 0.70); dirt = 0.95; }
	else if (k == 5) { raw = vec3(0.60, 0.70, 0.86); dirt = 0.97; }
	else if (k == 6) { raw = vec3(1.85, 1.90, 1.95); dirt = 1.10; }
	else { raw = vec3(1.34, 1.25, 1.06) * (1.0 + 0.15 * grain); dirt = 0.72; }
	vec3 m = mix(vec3(1.0), vec3(dirt), is_.z * (0.75 + 0.25 * grain));
	m = mix(m, raw, is_.y);
	m *= 1.0 + slope * (slope > 0.0 ? 0.9 : 1.0);
	if (k == 0) { m *= 1.0 - 0.50 * cracks(q, 4, 1.0) * (1.0 - is_.y); }
	m = mix(m, vec3(0.045, 0.042, 0.040) * (k == 5 ? vec3(5.0, 6.5, 8.5) : vec3(1.0)), clamp(is_.x, 0.0, 1.0));
	float keep = (1.0 - smoothstep(0.86, 1.0, length(q))) * (1.0 - smoothstep(0.75, 1.3, px));
	ALBEDO = mix(vec3(1.0), max(m, vec3(0.0)), keep);
	ALPHA = 1.0;
}
"""

var game: Node
var laid := 0
var _mat: ShaderMaterial
var _own_mat: ShaderMaterial
var _own_box: BoxMesh
var _i := 0
var _n := 0
var _bangs: Array = []
var _own := {}                     # what moves (instance id) -> its marks


func setup(g: Node) -> void:
	game = g
	if DisplayServer.get_name() == "headless":
		return
	_n = [500, 1100, 2000][Settings.quality]
	build(_n)
	for l in g.find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).visible:
			for m in [_mat, _own_mat]:
				m.set_shader_parameter("sun", (l as DirectionalLight3D).global_basis.z)
			break


func build(n: int) -> void:
	_n = n
	var noise := ImageTexture.create_from_image(_noise())
	_mat = _material(CODE, noise)
	_own_mat = _material(CODE.replace("//BODY ", ""), noise)
	var b := BoxMesh.new()
	b.material = _mat
	_own_box = BoxMesh.new()
	_own_box.material = _own_mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = b
	multimesh.instance_count = _n
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-600, -100, -600), Vector3(1200, 500, 1200))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _material(code: String, noise: Texture2D) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("nz", noise)
	m.render_priority = -9
	return m


## Two kinds of roughness that fit together at the edges: broad (red) and fine (green).
static func _noise() -> Image:
	var a := FastNoiseLite.new()
	a.seed = 11
	a.frequency = 0.045
	a.fractal_octaves = 3
	var b := FastNoiseLite.new()
	b.seed = 23
	b.frequency = 0.09
	b.fractal_octaves = 2
	var ia := a.get_seamless_image(128, 128)
	var ib := b.get_seamless_image(128, 128)
	ia.convert(Image.FORMAT_L8)
	ib.convert(Image.FORMAT_L8)
	var da := ia.get_data()
	var db := ib.get_data()
	var d := PackedByteArray()
	d.resize(128 * 128 * 2)
	for i in 128 * 128:
		d[i * 2] = da[i]
		d[i * 2 + 1] = db[i]
	var im := Image.create_from_data(128, 128, false, Image.FORMAT_RG8, d)
	im.generate_mipmaps()
	return im


# ---------------------------------------------------------------- a bullet has hit something
## How big a hole a gun makes, next to the rifle's.
static func calibre(dmg: float) -> float:
	return clampf(sqrt(dmg / 36.0), 0.62, 1.9)


func hit(body: Object, p: Vector3, n: Vector3, dir: Vector3, dmg: float, surface: String, thick := false, along := Vector3.ZERO) -> void:
	if _mat == null or surface in NOT or n.length() < 0.5:
		return
	var kind: int = KIND.get(surface, STONE)
	n = n.normalized()
	if surface == "sand" and n.y < 0.6:          # sand that stands up is in a bag
		kind = BAG
	if kind == METAL and (thick or dmg < 32.0 or absf(dir.dot(n)) < 0.34):          # small bullets, and those from the side, don't get through
		kind = ARMOUR
	if game and game.level.has_method("on_train") and int(game.mission.step) in [4, 5] and not game.level.on_train(p):          # the mountains fly past: nothing stays where it was
		return
	var node := body as Node3D
	var moves: bool = node != null and not (node is StaticBody3D and not node is AnimatableBody3D)
	_lay(kind, p, n, dir, calibre(dmg), node if moves else null, 0.7 if moves else 0.30, along)


## The splinters of a grenade in everything round it: a moment later, when what falls has fallen.
func shrapnel(p: Vector3, r: float) -> void:
	if _mat and game.near_camera(p, 70.0) and _bangs.size() < 6:
		_bangs.append([game.clock + 0.2, p, r])


func _physics_process(_dt: float) -> void:
	if not _bangs.is_empty() and game.clock > float(_bangs[0][0]):
		var b: Array = _bangs.pop_front()
		_splinters(b[1], b[2])


func _splinters(p: Vector3, r: float) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.from = p + Vector3(0, 0.35, 0)
	q.collision_mask = 1
	for i in [16, 26, 40][Settings.quality]:
		var d := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.55), randf_range(-1, 1)).normalized()
		q.to = q.from + d * r
		var h := space.intersect_ray(q)
		if not h.is_empty():
			hit(h["collider"], h["position"], h["normal"], d, randf_range(9.0, 45.0), str((h["collider"] as Object).get_meta("surface", "stone")))


func _lay(kind: int, p: Vector3, n: Vector3, dir: Vector3, k: float, on: Node3D, deep: float, along: Vector3) -> void:
	laid += 1
	var seed_ := randf()
	var wide: float = WIDE[kind] * k * randf_range(0.85, 1.2)
	# which way is "along": the grain of the wood, down for what trickles, the way the bullet went if it came from the side
	var flat := dir - n * dir.dot(n)
	var slant := clampf(flat.length(), 0.0, 1.0)
	var long_ := 1.0
	var z: Vector3
	if slant > 0.80 and kind != WOOD and kind != BAG:
		z = flat.normalized()
		long_ = clampf(1.0 / maxf(0.30, absf(dir.dot(n))) * 0.62, 1.0, 2.1)
	elif along != Vector3.ZERO and absf(along.dot(n)) < 0.7:
		z = (along - n * along.dot(n)).normalized()
	elif absf(n.y) < 0.9:
		z = (Vector3.DOWN - n * Vector3.DOWN.dot(n)).normalized()
	else:
		z = n.cross(Vector3(1, 0, 0)).normalized()
	if not kind in [WOOD, BAG] and long_ == 1.0:
		z = z.rotated(n, randf() * TAU)
	elif kind == WOOD:
		z = z.rotated(n, randf_range(-0.05, 0.05))
	var x := n.cross(z).normalized()
	var at := Transform3D(Basis(x * wide * 2.0, n * deep, z * wide * long_ * 2.0), p)
	var c := Color(float(kind), seed_, wide, long_)
	if on:
		_on_body(on, at, c)
		return
	multimesh.set_instance_transform(_i, at)
	multimesh.set_instance_custom_data(_i, c)
	_i = (_i + 1) % _n
	if multimesh.visible_instance_count < _n:
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, _i if _i > 0 else _n)


## A car, a truck, a barrel that rolls: the mark goes with it.
func _on_body(on: Node3D, at: Transform3D, c: Color) -> void:
	var id := on.get_instance_id()
	var l: Array = _own.get_or_add(id, [])
	var m: MeshInstance3D
	if l.size() >= MOST_ON_BODY:
		m = l.pop_front()
		if not is_instance_valid(m):
			m = null
	if m == null:
		m = MeshInstance3D.new()
		m.mesh = _own_box
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(m)
	m.global_transform = at
	m.set_instance_shader_parameter("own", Vector4(c.r, c.g, c.b, c.a))          # (not a Color: that would be changed on the way)
	l.append(m)
