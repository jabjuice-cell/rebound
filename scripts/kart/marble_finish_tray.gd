class_name MarbleFinishTray
extends Node3D
## A flared, felt-lined wooden receiver beyond the timing line.
var front: Vector3
var direction: Vector3
var right: Vector3
var length: float
var bell: AudioStreamPlayer3D
var mouth_vertices := PackedVector3Array()

func build(track: KartTrack) -> void:
	var c := Rules.kart
	front = track.surface_point(track.curve,track.length)
	direction = track.tangent(track.curve,track.length)
	direction.y = 0
	direction = direction.normalized()
	right = direction.cross(Vector3.UP).normalized()
	length = float(c.finish_tray_length)
	var vertices := PackedVector3Array()
	var floor_view := SurfaceTool.new()
	var physical := SurfaceTool.new()
	for st in [floor_view,physical]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := int(length*2)+1
	for row in rows:
		var distance := float(row)*0.5
		var half := width_at(distance)*0.5
		var centre := front+direction*distance
		centre.y = track.height_at_z(centre.z)
		for q: Vector2 in [Vector2(-half,0),Vector2(0,0),Vector2(half,0),Vector2(-half,1.8),Vector2(half,1.8)]:
			var p := centre+right*q.x+Vector3.UP*q.y
			p.y = track.height_at_z(p.z)+q.x*tan(track.bank_at_z(front.z))*(1.0-smoothstep(0,float(c.finish_tray_flare),distance))+q.y
			if row==0:
				mouth_vertices.append(p)
			vertices.append(p)
			for st in [floor_view,physical]:
				st.set_uv(Vector2(q.x*0.3,distance*0.3+q.y*0.3))
				st.add_vertex(p)
	for row in rows-1:
		for pair: Vector2i in [Vector2i(0,1),Vector2i(1,2),Vector2i(3,0),Vector2i(2,4)]:
			var a := row*5+pair.x
			var b := (row+1)*5+pair.x
			var d := (row+1)*5+pair.y
			var e := row*5+pair.y
			for index in [a,b,e,e,b,d]:
				physical.add_index(index)
				floor_view.add_index(index)
	# Closed end: the felt lining absorbs contact rather than bouncing balls out.
	var last := (rows-1)*5
	for index in [last,last+3,last+2,last+2,last+3,last+4]:
		physical.add_index(index)
		floor_view.add_index(index)
	physical.generate_normals()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("felt")
	body.add_to_group("marble_finish_tray")
	var shape := CollisionShape3D.new()
	shape.shape = physical.commit().create_trimesh_shape()
	shape.shape.backface_collision = true
	body.add_child(shape)
	add_child(body)
	floor_view.generate_normals()
	var lining := MeshInstance3D.new()
	lining.mesh = floor_view.commit()
	lining.material_override = CraftMat.felt(Color("487957"))
	add_child(lining)
	# Substantial wooden outer shell and lip, with the same gently flared shape.
	var builder := LevelBuilder.new(self)
	for row in int(length):
		var d := float(row)+0.5
		var half := width_at(d)*0.5
		for side in [-1.0,1.0]:
			var p := front+direction*d+right*half*float(side)+Vector3.UP*0.9
			p += right*float(side)*0.16
			var plank := builder.box(p,Vector3(0.3,1.9,1.08),Color.WHITE,[],0)
			(plank.get_child(1) as MeshInstance3D).material_override = KartTrack.rail_material()
			var next_half := width_at(minf(length,d+0.1))*0.5
			var tangent := direction+right*float(side)*(next_half-half)/0.1
			plank.rotation.y = atan2(tangent.x,-tangent.z)
	var end := builder.box(front+direction*(length+0.16)+Vector3.UP*0.9,Vector3(float(c.finish_tray_width)+0.6,1.9,0.3),Color.WHITE,[],0)
	(end.get_child(1) as MeshInstance3D).material_override = KartTrack.rail_material()
	builder.box(front+direction*length*0.5-Vector3.UP*0.18,Vector3(float(c.finish_tray_width)+0.6,0.3,length),Color("b48a54"),[],0)
	for d in [6.0,length-6]:
		for side in [-1.0,1.0]:
			var foot := front+direction*float(d)+right*(width_at(float(d))*0.5-0.5)*float(side)
			builder.box(foot-Vector3.UP*4.1,Vector3(0.45,8,0.45),Color("a88252"),[],0)
	builder.signpost(front+direction*(length-2)+Vector3(0,3,0),"THE SEWING BOX\nMarble catch tray")
	bell = AudioStreamPlayer3D.new()
	bell.stream = preload("res://audio/sfx/chime.wav")
	bell.position = front-direction*25+Vector3.UP*2
	bell.unit_size = 12
	bell.max_distance = 55
	bell.volume_db = -14
	add_child(bell)

func width_at(distance: float) -> float:
	return lerpf(float(Rules.kart.track_width),float(Rules.kart.finish_tray_width),smoothstep(0,float(Rules.kart.finish_tray_flare),distance))

func contains(p: Vector3) -> bool:
	var delta := p-front
	var d := delta.dot(direction)
	return d>=0 and d<=length and absf(delta.dot(right))<width_at(d)*0.5
