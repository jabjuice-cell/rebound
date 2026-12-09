class_name BashOpponent
extends StaticBody3D
## Reusable opponent contract: take_bash(impulse: Vector3, damage: int).
var health := 3
var hits := 0
var knocked_out := false
var _home := Vector3.ZERO
var _visual: Node3D
var _kick := Vector3.ZERO
func _ready() -> void:
	collision_layer = 16
	add_to_group("opponent")
	add_to_group("resettable")
	_home = position
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.1
	shape.shape = capsule
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	var model := MeshInstance3D.new()
	model.mesh = CapsuleMesh.new()
	model.mesh.radius = 0.38
	model.mesh.height = 1.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("db8b83")
	mat.roughness = 0.85
	model.material_override = mat
	_visual.add_child(model)
	for side in [-1,1]:
		var eye := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.05
		sphere.height = 0.1
		eye.mesh = sphere
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("24263a")
		eye.material_override = ink
		_visual.add_child(eye)
		eye.position = Vector3(side*0.12,0.18,0.35)
func take_bash(impulse: Vector3, damage: int) -> void:
	if knocked_out: return
	health -= damage
	hits += 1
	_kick = impulse * 0.12
	if health <= 0:
		knocked_out = true
		set_deferred("collision_layer",0)
func _process(delta: float) -> void:
	_kick = _kick.move_toward(Vector3.ZERO, delta * 5)
	_visual.position = _kick
	_visual.rotation.z = lerpf(_visual.rotation.z, -PI*0.5 if knocked_out else _kick.x*0.4, 1-exp(-12*delta))
func reset() -> void:
	health = 3
	hits = 0
	knocked_out = false
	_kick = Vector3.ZERO
	position = _home
	collision_layer = 16
