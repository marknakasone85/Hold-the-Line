extends Node3D
## One of the six with a face, as somebody to look at: hiding, found, tied up on the ground, dragged out (captive.gd is the one that walks
## behind you). Poses: soldier_move.gd POSES. Used by hideout.gd (where he hides), arrest.gd (the scene) and farewell.gd (at the end).
##   setup("regent")   be("tied", secs)   tick(dt)   cushion() -> something soft under his chin (the FAMILY version)

const Models := preload("res://scripts/line/soldier_model.gd")
const R := preload("res://scripts/line/soldier_rig.gd")
const LOOKS := {"regent": "regent", "marshal": "marshal_bare", "falconer": "falconer", "colonel": "colonel", "admiral": "admiral", "scorn": "scorn_boss"}
const NAMES := {"regent": "The Regent", "marshal": "The Marshal", "falconer": "The Falconer", "colonel": "The Colonel", "admiral": "The Admiral", "scorn": "Scorn"}

var who := ""
var model: Node3D
var st := {"speed": 0.0}
var _sk: Skeleton3D
var _ring: MeshInstance3D          # round his ankles
var _cord: MeshInstance3D          # from there to his wrists
var _soft: MeshInstance3D
var _over: MeshInstance3D          # the blanket


func setup(id: String) -> void:
	who = id
	model = Models.build_soldier("assault", 0, str(LOOKS.get(id, "scorn")))
	add_child(model)
	_sk = model.get_node("Skeleton")


## Where he hides: how = a pose (hide_deep: the same, but you only see him from in front), or "blanket": he sits under one and thinks he's a parcel.
func hide_in(how: String) -> void:
	be({"blanket": "huddle", "hide_deep": "hide_under"}.get(how, how), 0.0)
	if how == "blanket" and _over == null:
		_over = _blanket()
		add_child(_over)


## Somebody pulls it off him.
func uncover(after: float) -> void:
	if _over == null:
		return
	var tw := create_tween()
	tw.tween_interval(after)
	tw.tween_property(_over, "position", Vector3(1.1, 0.55, 0.5), 0.32).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_over, "rotation", Vector3(0.5, 0.4, -1.2), 0.32)
	tw.parallel().tween_property(_over, "scale", Vector3(0.75, 0.75, 0.75), 0.32)
	tw.tween_property(_over, "position", Vector3(2.0, -0.6, 0.8), 0.25)


func uncovered() -> void:
	if _over:
		_over.queue_free()
		_over = null


## He's in his pose at once, not on the way to it.
func settle() -> void:
	tick(1.0)
	tick(1.0 / 60.0)


## By himself, while he hides in the level.
var alive := false

func _process(dt: float) -> void:
	if alive and is_visible_in_tree():
		var c := get_viewport().get_camera_3d()
		if c and c.global_position.distance_to(global_position) < 30.0:
			tick(dt)


## An army blanket with a stripe, over somebody who sits with his knees up. His boots stick out.
func _blanket() -> MeshInstance3D:
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var p := func(i: int, j: int) -> Vector3:
		var a := TAU * i / n
		var k := j / 8.0
		var r := 0.17 + 0.36 * pow(k, 0.65) + 0.035 * sin(a * 5.0 + 1.0) * k * k
		var y := 0.93 * (1.0 - pow(k, 3.2)) + 0.02 * sin(a * 3.0) * (1.0 - k) + 0.012
		if k > 0.8 and sin(a) < -0.5:          # it's too short in front: his boots
			var open_ := (k - 0.8) / 0.2 * smoothstep(-0.5, -0.8, sin(a))
			r *= 1.0 - 0.30 * open_
			y += 0.15 * open_
		return Vector3(cos(a) * r * 0.90, y, sin(a) * r * 1.04 + lerpf(-0.17, -0.04, k))
	for j in 8:
		for i in n:
			var c := Color(0.55, 0.14, 0.10) if j == 5 else Color(0.30, 0.31, 0.25)
			var q: Array = [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			for t: int in [0, 1, 2, 0, 2, 3]:
				st_.set_color(c)
				st_.set_smooth_group(0)
				st_.add_vertex(q[t])
	for i in n:
		for v: Vector3 in [Vector3(0, 0.965, -0.17), p.call(i + 1, 0), p.call(i, 0)]:
			st_.set_color(Color(0.30, 0.31, 0.25))
			st_.set_smooth_group(0)
			st_.add_vertex(v)
	st_.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var o := MeshInstance3D.new()
	o.mesh = st_.commit()
	o.material_override = m
	return o


func be(pose: String, secs := 0.45) -> void:
	st["pose"] = pose
	st["pose_secs"] = secs


func tick(dt: float) -> void:
	Models.animate_soldier(model, st, dt)
	_bind(str(st.get("pose", "")) == "tied")


func eyes() -> Vector3:
	return _sk.to_global(_sk.get_bone_global_pose(R.NECK) * Vector3(0, 0.13, -0.08))


## Where somebody takes hold of him: his arm, just under the shoulder.
func arm(left: bool) -> Vector3:
	return _sk.to_global(_sk.get_bone_global_pose(R.ARM_L if left else R.ARM_R) * Vector3(0.05 * (-1.0 if left else 1.0), -0.13, 0.0))


## Ankles together, and a short line from there to his wrists.
func _bind(on: bool) -> void:
	if on and _ring == null:
		var white := StandardMaterial3D.new()
		white.albedo_color = Color(0.90, 0.90, 0.88)
		white.roughness = 0.45
		_ring = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.052
		t.outer_radius = 0.060
		t.rings = 20
		t.ring_segments = 6
		_ring.mesh = t
		_ring.material_override = white
		_sk.add_child(_ring)
		_cord = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0045
		c.bottom_radius = 0.0045
		c.height = 1.0
		c.radial_segments = 6
		c.rings = 1
		_cord.mesh = c
		_cord.material_override = white
		_sk.add_child(_cord)
		for n: MeshInstance3D in [_ring, _cord]:
			n.layers = (model.get_node("Skeleton/Mesh") as MeshInstance3D).layers
	if _ring == null:
		return
	_ring.visible = on
	_cord.visible = on
	if not on:
		return
	var fl := _sk.get_bone_global_pose(R.FOOT_L)
	var fr := _sk.get_bone_global_pose(R.FOOT_R)
	var kl := _sk.get_bone_global_pose(R.KNEE_L).origin
	var kr := _sk.get_bone_global_pose(R.KNEE_R).origin
	var up := ((kl - fl.origin) + (kr - fr.origin)).normalized()
	var x := fr.origin - fl.origin
	x = (x - up * x.dot(up)).normalized()
	var mid := (fl.origin + fr.origin) * 0.5 + up * 0.075
	_ring.transform = Transform3D(Basis(x * 1.9, up * 1.3, x.cross(up) * 1.05), mid)
	var hand := (_sk.get_bone_global_pose(R.HAND_L).origin + _sk.get_bone_global_pose(R.HAND_R).origin) * 0.5
	var d := hand - mid
	var y := d.normalized()
	var a := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	_cord.transform = Transform3D(Basis(a, d, a.cross(y)), mid + d * 0.5)


## The Marshal's hat looks good on Tumbo (level 5, and at the goodbye).
static func beret_on(ape: Node3D) -> void:
	var head := ape.find_child("Hat", true, false)
	if head == null:
		return
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.48, 0.07, 0.08)
	red.roughness = 0.9
	var beret := SphereMesh.new()
	beret.radius = 0.19
	beret.height = 0.15
	var m := MeshInstance3D.new()
	m.mesh = beret
	m.material_override = red
	m.position = Vector3(0.03, 0.03, 0)
	m.rotation = Vector3(0, 0, -0.22)
	head.add_child(m)


func uncushion() -> void:
	if _soft:
		_soft.queue_free()
		_soft = null


func cushion() -> void:
	if _soft:
		return
	_soft = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.21
	s.height = 0.20
	s.radial_segments = 24
	s.rings = 10
	_soft.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.16, 0.20)
	m.roughness = 0.95
	_soft.material_override = m
	add_child(_soft)
	_soft.scale = Vector3(1.0, 1.0, 0.72)
	_soft.position = Vector3(0, 0.080, -0.64)
