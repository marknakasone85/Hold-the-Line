extends Node3D
## Peanut's string (level 4; the owner, 2026-12-26: "following the bomb rat in africa was not obvious, if it could mark the path with a bright
## green string"). She has the end of it in her harness and pulls it along: wherever it lies she has walked, and it goes round the mines.
## A glowing green string a hand above the grass, on a little peg every few metres, and the same line on both maps.
##   lay(p, fresh)      the next point (fresh = a new piece starts here)      pts: [PackedVector3Array], one for each piece
##   last()             where it ends                                         left_of(p) -> how far along you are (metres from p to its end)

const GREEN := Color(0.0, 0.95, 0.06)
const UP := 0.42                      # above the ground: the grass is knee-high in places
const PEG := 3                        # every so many points

var pts: Array = []
var _mat: StandardMaterial3D
var _wood: StandardMaterial3D
var _rope: CylinderMesh
var _peg: CylinderMesh
var _knob: SphereMesh


func _init() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = GREEN
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.disable_fog = true
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color(0.95, 0.93, 0.85)
	_wood.roughness = 0.9
	_rope = CylinderMesh.new()
	_rope.top_radius = 0.042
	_rope.bottom_radius = 0.042
	_rope.height = 1.0
	_rope.radial_segments = 6
	_rope.rings = 1
	_rope.material = _mat
	_peg = CylinderMesh.new()
	_peg.top_radius = 0.022
	_peg.bottom_radius = 0.016
	_peg.height = UP + 0.24
	_peg.radial_segments = 6
	_peg.rings = 1
	_peg.material = _wood
	_knob = SphereMesh.new()
	_knob.radius = 0.10
	_knob.height = 0.20
	_knob.radial_segments = 10
	_knob.rings = 6
	_knob.material = _mat


func lay(p: Vector3, fresh := false) -> void:
	if pts.is_empty() or fresh:
		pts.append(PackedVector3Array())
	var row: PackedVector3Array = pts[-1]
	if not row.is_empty() and row[-1].distance_to(p) > 0.05:
		var a := row[-1] + Vector3(0, UP, 0)
		var b := p + Vector3(0, UP, 0)
		var m := _part(_rope, (a + b) * 0.5)
		m.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
		m.scale = Vector3(1, a.distance_to(b) + 0.02, 1)
	if row.size() % PEG == 0:
		_part(_peg, p + Vector3(0, UP * 0.5 - 0.02, 0))
		_part(_knob, p + Vector3(0, UP + 0.13, 0))
	row.append(p)
	pts[-1] = row


func _part(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	return m


func last() -> Vector3:
	return pts[-1][-1] if not pts.is_empty() and not pts[-1].is_empty() else Vector3.INF


## The point of it nearest to `p`: [piece, index, how far away], [] = there's none yet.
func nearest(p: Vector3) -> Array:
	var best := []
	for i in pts.size():
		for k in pts[i].size():
			var d := Vector2(pts[i][k].x - p.x, pts[i][k].z - p.z).length()
			if best.is_empty() or d < float(best[2]):
				best = [i, k, d]
	return best
