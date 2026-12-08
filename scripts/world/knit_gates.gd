class_name KnitGates
extends RefCounted
## Level pieces for Knit's unravel (design/16-movesets.md): needle eyes and guide holes. Static builders, no state.
## The unravelling needle and ball are not physics bodies, so a wall with an eye-shaped opening lets them through by
## geometry; an invisible gate (layer MASK_EYE) fills the opening so everyone walking still bounces off.

const EYE_W := 1.4
const EYE_H := 2.4
const WALL_HALF := 3.2
const WALL_T := 0.3
const GATE_LAYER := 32


static func _box(parent: Node3D, size: Vector3, at: Vector3, layer: int, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	if layer == 1:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		mi.material_override = m
		body.add_child(mi)
	parent.add_child(body)
	body.position = at
	return body


## A big sewing-needle eye set in a thin wall. `pos` is the centre of the opening, `facing` the way through it (horizontal).
## Walkers are stopped by the invisible gate in the opening; the unravelling needle and ball pass through.
static func needle_eye(parent: Node3D, pos: Vector3, facing: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.add_to_group("needle_eye")
	holder.set_meta("facing", facing)
	parent.add_child(holder)
	var fwd := Vector3(facing.x, 0.0, facing.z).normalized()
	holder.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), pos)
	var low := -EYE_H * 0.5
	var high := EYE_H * 0.5 + 1.6
	var mid := (low + high) * 0.5
	var col := Color(0.78, 0.7, 0.92)
	var side_w := WALL_HALF - EYE_W * 0.5
	for s in [-1.0, 1.0]:
		_box(holder, Vector3(side_w, high - low, WALL_T), Vector3(s * (EYE_W * 0.5 + side_w * 0.5), mid, 0.0), 1, col)
	_box(holder, Vector3(EYE_W, high - EYE_H * 0.5, WALL_T), Vector3(0.0, (EYE_H * 0.5 + high) * 0.5, 0.0), 1, col)
	var gate := _box(holder, Vector3(EYE_W, EYE_H, WALL_T), Vector3.ZERO, GATE_LAYER, col)
	gate.add_to_group("needle_eye_gate")
	var veil := MeshInstance3D.new()  # a faint haze across the opening: you can see it is shut to walkers
	var qm := QuadMesh.new()
	qm.size = Vector2(EYE_W, EYE_H)
	veil.mesh = qm
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(1.0, 0.9, 0.7, 0.18)
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	veil.material_override = vm
	holder.add_child(veil)
	var ring := MeshInstance3D.new()  # the oval rim of the eye
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.6
	ring.mesh = tm
	ring.rotation.x = PI * 0.5
	ring.scale = Vector3(EYE_W * 0.5 / 0.55, 1.0, EYE_H * 0.5 / 0.55)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.85, 0.87, 0.92)
	rm.metallic = 0.8
	rm.roughness = 0.3
	ring.material_override = rm
	holder.add_child(ring)
	return holder


## A row of small rings. When the steered needle enters the first one, it is threaded through the rest along the
## polyline (horizontal: heights are ignored). `points` are world positions.
static func guide_holes(parent: Node3D, points: Array[Vector3]) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	var chain: Array = Array(points)
	for i in points.size():
		var ring := Node3D.new()
		ring.add_to_group("guide_hole")
		ring.set_meta("index", i)
		ring.set_meta("chain", chain)
		holder.add_child(ring)
		var tangent := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		tangent.y = 0.0
		if tangent.length() < 0.01:
			tangent = Vector3.FORWARD
		ring.global_transform = Transform3D(Basis.looking_at(tangent.normalized(), Vector3.UP), points[i])
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.38
		tm.outer_radius = 0.5
		mi.mesh = tm
		mi.rotation.x = PI * 0.5
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.8, 0.35)
		m.metallic = 0.6
		m.roughness = 0.3
		mi.material_override = m
		ring.add_child(mi)
	return holder
