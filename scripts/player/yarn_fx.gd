class_name YarnFx
extends Node3D
## Knit's yarn. Purely visual (gameplay never reads it):
##  - a loose tail (a little rope) that dangles behind, and whips out to point where a charge will go,
##  - a strand laid behind the ball as it rolls, which drapes down onto the floor and fades away,
##  - the taut thread to a pin while swinging.

const TAIL_N := 12
const TAIL_SEG := 0.13
const MAX_TRAIL := 320

var trail_life: float = 6.0
var trail_spacing: float = 0.22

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
	var mat := StandardMaterial3D.new()  # glowing glass thread
	mat.albedo_color = color.lightened(0.25)
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.9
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
		charge_k: float, latched: bool, ball_center: Vector3, pin: Vector3) -> void:
	if _mm_tail == null:
		return
	_time += delta
	_charge_k = charge_k if charging else move_toward(_charge_k, 0.0, delta * 6.0)
	_update_tail(delta, anchor, charging, aim, charge_k, ball_bottom.y)
	_update_trail(delta, rolling, ball_bottom)
	_thread.visible = latched
	if latched:
		_thread.global_transform = _seg_xf(ball_center, Vector3(pin.x, ball_center.y, pin.z), 0.035)


func _update_tail(delta: float, anchor: Vector3, charging: bool, aim: Vector3, k: float, floor_y: float) -> void:
	if _tail.size() != TAIL_N:
		_tail.resize(TAIL_N)
		_tail_prev.resize(TAIL_N)
		for i in TAIL_N:
			_tail[i] = anchor + Vector3.DOWN * TAIL_SEG * float(i)
			_tail_prev[i] = _tail[i]
	_tail[0] = anchor
	_tail_prev[0] = anchor
	var side := aim.cross(Vector3.UP).normalized() if aim.length() > 0.01 else Vector3.RIGHT
	for i in range(1, TAIL_N):
		var p := _tail[i]
		var v := (p - _tail_prev[i]) * 0.9
		_tail_prev[i] = p
		if charging:
			# whip out along the aim and stiffen as the charge fills; a buzzing wiggle near full charge
			var reach := TAIL_SEG * float(i) * (0.9 + 0.7 * k)  # grows to about 2.5 m at full charge
			var wig := side * sin(_time * 28.0 - float(i) * 0.8) * 0.06 * k * float(i) / float(TAIL_N)
			var droop := Vector3.DOWN * 0.012 * float(i * i) * (1.0 - k)
			var target := anchor + aim * reach + droop + wig
			p = p.lerp(target, 1.0 - exp(-(14.0 + 40.0 * k) * delta))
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
				var seg := TAIL_SEG * (1.0 + 0.7 * _charge_k)
				var diff := (l - seg) / l
				if i == 1:
					_tail[i] = b - d * diff
				else:
					_tail[i - 1] = a + d * diff * 0.5
					_tail[i] = b - d * diff * 0.5
		_tail[0] = anchor
	var r := 0.035 + (0.03 * k if charging else 0.0)
	for i in range(1, TAIL_N):
		_mm_tail.set_instance_transform(i - 1, _seg_xf(_tail[i - 1], _tail[i], r))
	_mm_tail.visible_instance_count = TAIL_N - 1
	_knot.global_position = _tail[TAIL_N - 1]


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
