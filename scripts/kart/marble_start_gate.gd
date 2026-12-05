class_name MarbleStartGate
extends Node3D
## A real wooden stop lifts vertically to release the pack.
var plank: AnimatableBody3D
var rise := 0.0
var released := false

func build(track: KartTrack) -> void:
	var s := 13.0
	position = track.surface_point(track.curve,s)
	rotation.y = atan2(track.tangent(track.curve,s).x,-track.tangent(track.curve,s).z)
	var width := track.width_at_z(position.z)+0.4
	plank = AnimatableBody3D.new()
	plank.sync_to_physics = false
	plank.collision_layer = 1
	plank.collision_mask = 0
	plank.add_to_group("marble_start_gate")
	add_child(plank)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width,1.55,0.3)
	shape.shape = box
	plank.add_child(shape)
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	view.mesh = mesh
	view.material_override = KartTrack.rail_material()
	plank.add_child(view)
	var b := LevelBuilder.new(self)
	for side in [-1.0,1.0]:
		b.box(Vector3(float(side)*(width/2+0.2),1.8,0),Vector3(0.25,4,0.4),Color("aa7843"),[],0)
	b.box(Vector3(0,3.75,0),Vector3(width+0.7,0.3,0.5),Color("aa7843"),[],0)
	b.signpost(Vector3(width/2+2,2,0),"MARBLE RELEASE\nWait for the wooden gate")
	reset()

func reset() -> void:
	rise = 0
	released = false
	plank.position.y = 0.72

func release() -> void:
	released = true

func step(dt: float) -> void:
	if released:
		rise = minf(1.0,rise+dt/0.65)
	plank.position.y = 0.72+smoothstep(0,1,rise)*2.5
