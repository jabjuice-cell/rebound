class_name KartTrack
extends Node3D
## All road meshes, collision and progress derive from these curves.
var curve: Curve3D
var routes: Array[Curve3D] = []
var branches: Array[Curve3D] = []
var length: float

func _ready() -> void:
	var points: Array[Vector3] = [Vector3(0,12,20), Vector3(0,12,-45),
		Vector3(24,26,-110),Vector3(-24,10,-180),Vector3(26,36,-250),Vector3(-24,12,-320),
		Vector3(25,25,-390),Vector3(-24,8,-450),Vector3(0,18,-500),
		Vector3(65,34,-550),Vector3(90,18,-610),Vector3(65,8,-670),Vector3(0,12,-720),
		Vector3(-26,31,-780),Vector3(26,11,-840),Vector3(-24,27,-900),Vector3(0,22,-950),
		Vector3(-65,38,-1010),Vector3(-100,19,-1080),Vector3(-100,9,-1150),Vector3(-65,29,-1220),Vector3(0,14,-1290),
		Vector3(26,32,-1350),Vector3(-26,11,-1420),Vector3(26,27,-1490),Vector3(-26,7,-1560),
		Vector3(26,22,-1630),Vector3(0,8,-1690),Vector3(0,8,-1790)]
	curve = make_curve(points)
	length = curve.get_baked_length()
	branches.append(make_curve([Vector3(0,18,-500), Vector3(0,12,-720)]))
	branches.append(make_curve([Vector3(0,22,-950), Vector3(0,14,-1290)]))
	for choice in 3:
		var route_points: Array[Vector3] = []
		for p in points:
			if choice == 1 and p.z < -500 and p.z > -720:
				continue
			if choice == 2 and p.z < -950 and p.z > -1290:
				continue
			route_points.append(p)
		routes.append(make_curve(route_points))
	_build_road(curve, float(Rules.kart.track_width), false)
	for branch in branches:
		_build_road(branch, float(Rules.kart.shortcut_width), true)
	var b := LevelBuilder.new(self)
	b.signpost(Vector3(4,26,-970), "SKY THREAD\nVery narrow tape shortcut\nStick / WASD to roll · A / Space to jump")
	b.signpost(Vector3(4,22,-520), "NEEDLE'S EYE\nBalance on the sticky tape")
	for mark in [[-80.0, "1  /  ROLLER RISE"], [-360.0, "2  /  THE SWITCHBACKS"], [-780.0, "3  /  THREAD THE NEEDLE"], [-1360.0, "4  /  THE HOME STITCH"]]:
		var s := curve.get_closest_offset(Vector3(0, 0, mark[0]))
		b.signpost(curve.sample_baked(s) + Vector3(-10, 4, 0), mark[1])
	_scenery(b)

static func make_curve(points: Array[Vector3]) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 2.0
	for i in points.size():
		var before := points[maxi(0, i-1)]
		var after := points[mini(points.size()-1, i+1)]
		var handle := (after-before) / 6.0
		# Identical fork tangents keep each alternate route on its actual road mesh.
		if points[i].z in [-500.0,-720.0,-950.0,-1290.0]:
			handle = Vector3(0,0,-25)
		c.add_point(points[i], -handle, handle)
	return c

func tangent(c: Curve3D, s: float) -> Vector3:
	return (c.sample_baked(minf(c.get_baked_length(), s+1)) - c.sample_baked(maxf(0, s-1))).normalized()

func nearest_road(p: Vector3) -> Vector3:
	var best := curve.sample_baked(curve.get_closest_offset(p))
	for branch in branches:
		var candidate := branch.sample_baked(branch.get_closest_offset(p))
		if p.distance_squared_to(candidate) < p.distance_squared_to(best):
			best = candidate
	return best

func _build_road(c: Curve3D, width: float, branch: bool) -> void:
	var b := LevelBuilder.new(self)
	var floor_mat := CraftMat.wood(Color("efd5a1")) if not branch else LevelBuilder.tape_material()
	floor_mat = floor_mat.duplicate()
	floor_mat.normal_enabled = false
	var wall_mat := CraftMat.wood(Color("b88b50"))
	var half := width / 2
	var n := int(ceil(c.get_baked_length() / 3.0))
	var path: Array = []
	var wall_path: Array = []
	for i in n+1:
		var p := c.sample_baked(minf(i*3.0, c.get_baked_length()))
		path.append(p)
		var open := false
		for fork in [-500.0, -720.0, -950.0, -1290.0]:
			if absf(p.z - fork) < (24.0 if not branch else 20.0):
				open = true
		if open or i == n or branch:
			if wall_path.size() > 1:
				for side in [-1.0, 1.0]:
					b._sweep_body(wall_path, [Vector2(side*half, 0), Vector2(side*half, float(Rules.kart.wall_height)), Vector2(side*(half+0.25), float(Rules.kart.wall_height)), Vector2(side*(half+0.25), 0)], wall_mat, ["kart_wall"])
			wall_path = []
		else:
			wall_path.append(p)
	if branch:
		_tape_deck(c,path,floor_mat)
	else:
		b._sweep_body(path, [Vector2(-half,0), Vector2(half,0)], floor_mat, [])
	# A single red strand follows the designer's pinboard route.
	var string_mat := CraftMat.felt(Color("ac4543"))
	b._sweep_body(path, [Vector2(-0.035,0.012), Vector2(0.035,0.012)], string_mat, [])
	# Raised ruler trestles make the climbs/drops readable from the chase camera.
	if not branch:
		for s in range(0,int(c.get_baked_length()),35):
			var p := c.sample_baked(s)
			for side in [-1.0,1.0]:
				var foot: Vector3 = p+tangent(c,s).cross(Vector3.UP).normalized()*float(side)*(half-0.35)
				var height: float = foot.y+6
				b.box(Vector3(foot.x,height/2-6,foot.z),Vector3(0.4,height,0.4),Color("a88252"),[],0)
	# Ruler ticks stay on the edge, leaving the driving line plain.
	for s in range(0, int(c.get_baked_length()), 10):
		var p := c.sample_baked(s)
		var right := tangent(c,s).cross(Vector3.UP)
		var tick := b.box(p + right*(half-0.6) + Vector3.UP*0.025, Vector3(0.65,0.025,0.07), Color("634b34"), [], 0)
		tick.basis = Basis(right.normalized(),right.normalized().cross(tangent(c,s)).normalized(),-tangent(c,s))

func _tape_deck(c: Curve3D, path: Array, material: Material) -> void:
	# Small tapered joins lead onto a long, unrailed 1.25 m balancing strip.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := c.get_baked_length()
	for i in path.size():
		var s := minf(i*3.0,total)
		var right := tangent(c,s).cross(Vector3.UP).normalized()
		var width := lerpf(float(Rules.kart.track_width),float(Rules.kart.shortcut_width),clampf(minf(s,total-s)/20.0,0,1))
		for side in [-1.0,1.0]:
			st.set_uv(Vector2(float(side)*width/2,s/5))
			st.add_vertex(path[i]+right*float(side)*width/2)
	for i in path.size()-1:
		for index in [i*2,(i+1)*2,i*2+1,i*2+1,(i+1)*2,(i+1)*2+1]:
			st.add_index(index)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(mi)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	(shape.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(shape)
	add_child(body)

func _scenery(b: LevelBuilder) -> void:
	# Workshop graph paper becomes a felt sewing table; all props sit outside the road.
	for z in range(0, 1801, 90):
		var s := curve.get_closest_offset(Vector3(0,0,-z))
		var p := curve.sample_baked(s)
		var blend := clampf(float(z)/1600.0, 0, 1)
		var paper := Color("daeaf0").lerp(Color("5e9877"), blend)
		var board := b.box(Vector3(p.x,-4.5,-z), Vector3(250,0.5,95), paper, [], 0)
		var mi := board.get_child(1) as MeshInstance3D
		mi.material_override = CraftMat.felt(paper) if z > 850 else CraftMat.pattern()
		if z < 850:
			for line in range(-100,101,10):
				b.box(Vector3(p.x+line,-4.23,-z),Vector3(0.07,0.03,90),Color("8eb8c6"),[],0)
			for line in range(-40,41,10):
				b.box(Vector3(p.x,-4.23,-z+line),Vector3(240,0.03,0.07),Color("8eb8c6"),[],0)
		for side in [-1.0,1.0]:
			var prop := p + Vector3(side*24,-3.9,0)
			if z < 850:
				var pencil := b.box(prop+Vector3(0,6,0),Vector3(1.2,12,1.2),Color("efbc42"),[],0)
				pencil.rotation.z = side*0.2
				b.box(prop+Vector3(0,12,0),Vector3(1.3,1.0,1.3),Color("e9bb9a"),[],0)
			else:
				LevelBuilder.decor_spool(self,prop,5,14,Color("1dabb2") if side < 0 else Color("7b59b3"))
				LevelBuilder.sewing_button(self,prop+Vector3(side*9,0,-16),5,Color("edbc3b"))
	# Real 3D landmark, visible above the entire gently turning route.
	var chest := b.box(Vector3(0,10,-1860), Vector3(90,28,38), Color("5f9870"),[],0)
	(chest.get_child(1) as MeshInstance3D).material_override = CraftMat.felt(Color("5f9870"))
	for child in chest.get_children():
		if child != chest.get_child(0) and child != chest.get_child(1):
			child.queue_free()
	b.box(Vector3(0,37,-1870), Vector3(92,3,44), Color("e8c08b"),[],0).rotation.x = -0.4
	b.box(Vector3(0,13,-1839),Vector3(10,9,2), Color("edc155"),[],0)
	for x in [-35,35]:
		LevelBuilder.decor_spool(self,Vector3(x,24,-1850),6,16,Color("34b3bd"))
	b.signpost(Vector3(0,11,-1800), "THE SEWING BOX")
	for x in [-6,6]:
		b.box(Vector3(x,13,-1765),Vector3(0.6,10,0.6),Color("e5c384"),[],0)
	b.box(Vector3(0,17.5,-1765),Vector3(13,2,0.3),Color("30b6bb"),[],0)
	b.signpost(Vector3(0,18,-1764),"FINISH")
