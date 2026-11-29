class_name YarnCurls
extends Node3D
## A tuft of springy yarn strands on Knit's head (thin, lots of them). Verlet chains pinned to the head bone, each pulled toward a curl-shaped
## rest pose, drawn as smoothed tubes. Deterministic: only the physics delta drives it.

const N := 9
const SEG := 0.05
const RADIUS := 0.04  # chunky yarn strands
const SIDES := 8
const SUB := 3  # tube rings per particle segment
const STRANDS := 9
# the head (matches art/blender/build_knit.py): centre, half-width, half-height, half-depth, in the model's space
const HEAD_C := Vector3(0.0, 0.2, 0.0)
const HEAD_W := 0.462
const HEAD_V := 0.336
const HEAD_D := 0.412
const GRAVITY := 6.0
const DAMPING := 0.92
const ITERATIONS := 3
const STIFFNESS := 0.18

var attach: BoneAttachment3D
var _mi: MeshInstance3D
var _im := ImmediateMesh.new()
var _off: Array = []  # per curl: Array of rest offsets in the head bone's frame
var _pos: Array = []
var _prev: Array = []
var _shown := false


## `model` is the node whose local space the root points are given in (the model root).
func setup(skeleton: Skeleton3D, model: Node3D, material: Material) -> bool:
	var head := skeleton.find_bone("head")
	if head < 0:
		return false
	attach = BoneAttachment3D.new()
	attach.bone_name = "head"
	skeleton.add_child(attach)
	top_level = true  # particles live in world space
	_mi = MeshInstance3D.new()
	_mi.mesh = _im
	_mi.material_override = material if material != null else StandardMaterial3D.new()
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi)
	var skel_in_model := Transform3D()  # skeleton -> model space, walked up the parents so it works outside the tree
	var n: Node = skeleton
	while n != model and n is Node3D:
		skel_in_model = (n as Node3D).transform * skel_in_model
		n = n.get_parent()
	var to_bone := skeleton.get_bone_global_rest(head).affine_inverse() * skel_in_model.affine_inverse()
	for c in STRANDS:
		# roots on a golden-angle spiral over the crown; each strand curls outward, a little differently
		var rr := 0.15 * sqrt((float(c) + 0.5) / float(STRANDS))
		var a := float(c) * 2.39996
		var x := cos(a) * rr
		var z := sin(a) * rr * 0.85 - 0.03
		var y := HEAD_C.y + HEAD_V * sqrt(maxf(1.0 - pow(x / HEAD_W, 2.0) - pow(z / HEAD_D, 2.0), 0.0)) + 0.03  # on top of the stitches
		var root := Vector3(x, y, z)
		var turn := atan2(-z, x) if rr > 0.03 else a
		var rot := Basis(Vector3.UP, turn)
		var rate := 0.85 + 0.3 * fposmod(float(c) * 0.618, 1.0)
		var offs: Array = []
		var p := Vector3.ZERO
		var phi := 0.1 * rr / 0.15
		for i in N:
			if i > 0:
				phi += (0.05 + 0.045 * i) * rate  # straight up first, then the tip curls over outward
				p += Vector3(sin(phi), cos(phi), 0.0) * SEG
			offs.append(to_bone * (root + rot * p))
		_off.append(offs)
		_pos.append([])
		_prev.append([])
	return true


func tick(delta: float, show: bool) -> void:
	if attach == null:
		return
	visible = show
	if not show:
		_shown = false
		return
	var xf := attach.global_transform
	var seg := SEG * xf.basis.x.length()
	for c in _off.size():
		var offs: Array = _off[c]
		var pos: Array = _pos[c]
		var prev: Array = _prev[c]
		if not _shown or pos.is_empty():
			pos.clear()
			prev.clear()
			for i in N:
				pos.append(xf * (offs[i] as Vector3))
				prev.append(pos[i])
		pos[0] = xf * (offs[0] as Vector3)
		prev[0] = pos[0]
		for i in range(1, N):
			var p: Vector3 = pos[i]
			var np := p + (p - (prev[i] as Vector3)) * DAMPING + Vector3.DOWN * GRAVITY * delta * delta
			np += (xf * (offs[i] as Vector3) - np) * STIFFNESS
			prev[i] = p
			pos[i] = np
		for _it in ITERATIONS:
			for i in range(1, N):
				var a: Vector3 = pos[i - 1]
				var d: Vector3 = (pos[i] as Vector3) - a
				var l := d.length()
				if l < 0.0001:
					continue
				var corr := d * ((l - seg) / l)
				if i == 1:
					pos[i] = (pos[i] as Vector3) - corr
				else:
					pos[i - 1] = a + corr * 0.5
					pos[i] = (pos[i] as Vector3) - corr * 0.5
	_shown = true
	_rebuild()


func _rebuild() -> void:
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in _pos.size():
		var pts := _smooth(_pos[c])
		var rings: Array = []
		var u := Vector3.RIGHT
		for k in pts.size():
			var t: Vector3 = ((pts[mini(k + 1, pts.size() - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
			u = (u - t * u.dot(t))
			if u.length() < 0.001:
				u = t.cross(Vector3.FORWARD)
			u = u.normalized()
			var v := t.cross(u)
			var ring: Array = []
			for s in SIDES:
				var ang := TAU * s / SIDES
				ring.append((u * cos(ang) + v * sin(ang)) as Vector3)
			rings.append(ring)
		for k in range(pts.size() - 1):
			var r0: Array = rings[k]
			var r1: Array = rings[k + 1]
			for s in SIDES:
				var s2 := (s + 1) % SIDES
				var p00: Vector3 = (pts[k] as Vector3) + (r0[s] as Vector3) * RADIUS
				var p01: Vector3 = (pts[k] as Vector3) + (r0[s2] as Vector3) * RADIUS
				var p10: Vector3 = (pts[k + 1] as Vector3) + (r1[s] as Vector3) * RADIUS
				var p11: Vector3 = (pts[k + 1] as Vector3) + (r1[s2] as Vector3) * RADIUS
				_tri(p00, r0[s], p10, r1[s], p01, r0[s2])
				_tri(p10, r1[s], p11, r1[s2], p01, r0[s2])
	_im.surface_end()


func _tri(a: Vector3, na: Vector3, b: Vector3, nb: Vector3, c: Vector3, nc: Vector3) -> void:
	_im.surface_set_normal(na)
	_im.surface_add_vertex(a)
	_im.surface_set_normal(nb)
	_im.surface_add_vertex(b)
	_im.surface_set_normal(nc)
	_im.surface_add_vertex(c)


## Catmull-Rom through the particles.
func _smooth(p: Array) -> Array:
	var out: Array = []
	for i in range(p.size() - 1):
		var p0: Vector3 = p[maxi(i - 1, 0)]
		var p1: Vector3 = p[i]
		var p2: Vector3 = p[i + 1]
		var p3: Vector3 = p[mini(i + 2, p.size() - 1)]
		for s in SUB:
			out.append(_cr(p0, p1, p2, p3, float(s) / SUB))
	out.append(p[p.size() - 1])
	return out


func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
