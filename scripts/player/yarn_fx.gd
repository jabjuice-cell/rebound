class_name YarnFx
extends Node3D
## Knit's yarn. Purely visual (gameplay never reads it):
##  - a loose tail (a little rope) that dangles behind, and whips out to point where a charge will go,
##  - a strand laid behind the ball as it rolls, which drapes down onto the floor and fades away,
##  - the taut thread to a pin while swinging.

const TAIL_N := 22
const TAIL_SEG := 0.04  # resting segment: a short tail (about 0.85 m)
const MAX_TRAIL := 320

var lay: bool = true  # false while the ball is charging or dashing: no strand behind a smash
var trail_life: float = 6.0
var trail_spacing: float = 0.22
var tail_seg: float = TAIL_SEG  # Yeo-Yo's cord is longer and thinner (set_cord)
var tail_r: float = 0.028

var _tail := PackedVector3Array()
var _tail_prev := PackedVector3Array()
var _trail := PackedVector3Array()
var _trail_age := PackedFloat32Array()
var _trail_floor := PackedFloat32Array()
var _trail_vy := PackedFloat32Array()
var _trail_break := PackedByteArray()  # 1 = no segment joining this point to the previous one
var _last_lay := Vector3.INF
var _time := 0.0
var _charge_k := 0.0
var _mm_tail: MultiMesh
var _mm_trail: MultiMesh
var _thread: MeshInstance3D
var _knot: MeshInstance3D


func setup(color: Color) -> void:
	top_level = true
	var mat := StandardMaterial3D.new()  # soft yarn, a gentle glow so the line reads
	mat.albedo_color = color.lightened(0.05)
	mat.roughness = 0.9
	mat.metallic_specular = 0.3
	mat.emission_enabled = true
	mat.emission = color * 0.35
	mat.emission_energy_multiplier = 0.6
	_mat = mat
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.material = mat
	_mm_tail = _make_mm(cyl, TAIL_N)
	_mm_trail = _make_mm(cyl, MAX_TRAIL)
	_thread = MeshInstance3D.new()
	_thread.mesh = cyl
	add_child(_thread)
	_thread.visible = false
	var knot_m := SphereMesh.new()
	knot_m.radius = 0.07
	knot_m.height = 0.14
	knot_m.material = mat
	_knot = MeshInstance3D.new()
	_knot.mesh = knot_m
	add_child(_knot)


var _mat: StandardMaterial3D


func set_color(color: Color) -> void:
	if _mat == null:
		return
	_mat.albedo_color = color.lightened(0.05)
	_mat.emission = color * 0.35  # a soft glow; it reads as yarn, not neon


## Yeo-Yo's cord: cream, thin, 1.6x longer, ending in a small finger loop instead of a knot.
func set_cord(on: bool) -> void:
	tail_seg = TAIL_SEG * (1.6 if on else 1.0)
	tail_r = 0.014 if on else 0.028
	if _knot == null:
		return
	if on:
		var loop := TorusMesh.new()
		loop.inner_radius = 0.06
		loop.outer_radius = 0.09
		loop.rings = 16
		loop.ring_segments = 6
		loop.material = _mat
		_knot.mesh = loop
	else:
		var knot_m := SphereMesh.new()
		knot_m.radius = 0.07
		knot_m.height = 0.14
		knot_m.material = _mat
		_knot.mesh = knot_m
	_tail.clear()
	_tail_prev.clear()


func reset() -> void:
	_tail.clear()
	_tail_prev.clear()
	_trail.clear()
	_trail_age.clear()
	_trail_floor.clear()
	_trail_vy.clear()
	_trail_break.clear()
	_last_lay = Vector3.INF
	if _mm_trail != null:
		_mm_trail.visible_instance_count = 0
		_thread.visible = false


## anchor: where the tail is tied on (the back of the body, or the front of the ball while charging).
func update(delta: float, anchor: Vector3, rolling: bool, ball_bottom: Vector3, charging: bool, aim: Vector3,
		charge_k: float, latched: bool, ball_center: Vector3, pin: Vector3, path: PackedVector3Array = PackedVector3Array()) -> void:
	if _mm_tail == null:
		return
	_time += delta
	_charge_k = charge_k if charging else move_toward(_charge_k, 0.0, delta * 6.0)
	if rolling and not charging:  # the loose tail is a character-mode detail: no dangling end on the ball
		_tail.clear()
		_tail_prev.clear()
		_mm_tail.visible_instance_count = 0
		_knot.visible = false
	else:
		_knot.visible = true
		_update_tail(delta, anchor, charging, aim, charge_k, ball_bottom.y, path)
	_update_trail(delta, rolling and lay, ball_bottom)
	_thread.visible = latched
	if latched:
		_thread.global_transform = _seg_xf(ball_center, pin, 0.035)


func _update_tail(delta: float, anchor: Vector3, charging: bool, aim: Vector3, k: float, floor_y: float,
		path: PackedVector3Array) -> void:
	if _tail.size() != TAIL_N:
		_tail.resize(TAIL_N)
		_tail_prev.resize(TAIL_N)
		for i in TAIL_N:
			_tail[i] = anchor + Vector3.DOWN * tail_seg * float(i)
			_tail_prev[i] = _tail[i]
	# while charging, the yarn lays itself along the predicted arc: 2 m at the start of a charge, 5 m at full
	var length := 2.0 + 3.0 * k
	var seg := length / float(TAIL_N - 1) if charging else tail_seg
	_tail[0] = anchor
	_tail_prev[0] = anchor
	var side := aim.cross(Vector3.UP).normalized() if aim.length() > 0.01 else Vector3.RIGHT
	for i in range(1, TAIL_N):
		var p := _tail[i]
		var v := (p - _tail_prev[i]) * 0.88
		_tail_prev[i] = p
		if charging and path.size() > 1:
			var target := _along(path, seg * float(i))
			target += side * sin(_time * 30.0 - float(i) * 0.6) * 0.04 * k * float(i) / float(TAIL_N)  # buzz near full
			p = p.lerp(target, 1.0 - exp(-(16.0 + 30.0 * k) * delta))
		else:
			p += v + Vector3.DOWN * 9.8 * delta * delta
			p.y = maxf(p.y, floor_y + 0.03)
		_tail[i] = p
	for it in 3:  # keep the segments at their length
		for i in range(1, TAIL_N):
			var a := _tail[i - 1]
			var b := _tail[i]
			var d := b - a
			var l := d.length()
			if l > 0.0001:
				var diff := (l - seg) / l
				if i == 1:
					_tail[i] = b - d * diff
				else:
					_tail[i - 1] = a + d * diff * 0.5
					_tail[i] = b - d * diff * 0.5
		_tail[0] = anchor
	var r := 0.016 + 0.004 * k if charging else tail_r  # thin and taut when pointing
	for i in range(1, TAIL_N):
		_mm_tail.set_instance_transform(i - 1, _seg_xf(_tail[i - 1], _tail[i], r))
	_mm_tail.visible_instance_count = TAIL_N - 1
	_knot.global_position = _tail[TAIL_N - 1]
	_knot.scale = Vector3.ONE * (0.6 if charging else 1.0)


## A point a given distance along a polyline (extends past the end in its last direction).
func _along(path: PackedVector3Array, dist: float) -> Vector3:
	var left := dist
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var l := a.distance_to(b)
		if left <= l and l > 0.0001:
			return a.lerp(b, left / l)
		left -= l
	var n := path.size()
	var dir := (path[n - 1] - path[n - 2]).normalized()
	return path[n - 1] + dir * left


func _update_trail(delta: float, rolling: bool, bottom: Vector3) -> void:
	if rolling:
		if _last_lay == Vector3.INF or bottom.distance_to(_last_lay) >= trail_spacing:
			var brk := 1 if _last_lay == Vector3.INF or bottom.distance_to(_last_lay) > 1.5 else 0
			_add_point(bottom + Vector3.UP * 0.03, brk)
			_last_lay = bottom
	else:
		_last_lay = Vector3.INF
	var keep := 0
	for i in _trail.size():
		var age := _trail_age[i] + delta
		if age > trail_life:
			continue
		var p := _trail[i]
		var vy := _trail_vy[i]
		if p.y > _trail_floor[i] + 0.001:  # yarn laid in the air drapes down onto the floor
			vy -= 18.0 * delta
			p.y = maxf(p.y + vy * delta, _trail_floor[i])
		_trail[keep] = p
		_trail_age[keep] = age
		_trail_floor[keep] = _trail_floor[i]
		_trail_vy[keep] = vy
		_trail_break[keep] = _trail_break[i] if keep > 0 else 1
		keep += 1
	_trail.resize(keep)
	_trail_age.resize(keep)
	_trail_floor.resize(keep)
	_trail_vy.resize(keep)
	_trail_break.resize(keep)
	var n := 0
	for i in range(1, _trail.size()):
		if _trail_break[i] == 1:
			continue
		var fade := 1.0 - _trail_age[i] / trail_life
		_mm_trail.set_instance_transform(n, _seg_xf(_trail[i - 1], _trail[i], 0.03 * fade + 0.006))
		n += 1
	_mm_trail.visible_instance_count = n


func _add_point(p: Vector3, brk: int) -> void:
	if _trail.size() >= MAX_TRAIL:
		_trail.remove_at(0)
		_trail_age.remove_at(0)
		_trail_floor.remove_at(0)
		_trail_vy.remove_at(0)
		_trail_break.remove_at(0)
	var floor_y := p.y - 4.0
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.DOWN * 6.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		floor_y = hp.y + 0.03
	_trail.append(p)
	_trail_age.append(0.0)
	_trail_floor.append(floor_y)
	_trail_vy.append(0.0)
	_trail_break.append(brk)


func _make_mm(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mm


## A unit cylinder stretched from a to b with radius r.
func _seg_xf(a: Vector3, b: Vector3, r: float) -> Transform3D:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return Transform3D(Basis.from_scale(Vector3(r, 0.0001, r)), a)
	var y := d / l
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Transform3D(Basis(x * r, y * l, z * r), (a + b) * 0.5)
