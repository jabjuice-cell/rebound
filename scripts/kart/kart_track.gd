class_name KartTrack
extends Node3D
## Connected road/rail sweep, mostly open corners and gentle momentum-fed rollers.
var curve: Curve3D
var routes: Array[Curve3D] = []
var branches: Array[Curve3D] = []
var gaps: Array[Dictionary] = []
var length: float
var bank_by_z: Dictionary = {}
var collision_strips: Array[Dictionary] = []

func height_at_z(z: float) -> float:
	var c := Rules.kart
	var height := lerpf(float(c.start_height),float(c.finish_height),clampf((float(c.start_z)-z)/(float(c.start_z)-float(c.end_z)),0,1))
	for roller in c.rollers:
		var distance := (z-float(roller.z))/float(roller.spread)
		height += float(roller.height)*exp(-distance*distance)
	return height

func slope_at_z(z: float) -> float:
	return (height_at_z(z+0.25)-height_at_z(z-0.25))/0.5

func offset_at_z(c: Curve3D, z: float) -> float:
	# Z is monotonic through every sweep. Nearest-to-X=0 is not track order.
	var lo := 0.0
	var hi := c.get_baked_length()
	for iteration in 18:
		var mid := (lo+hi)*0.5
		if c.sample_baked(mid).z>z:
			lo = mid
		else:
			hi = mid
	return (lo+hi)*0.5

func surface_point(c: Curve3D, s: float) -> Vector3:
	var p := c.sample_baked(s)
	p.y = height_at_z(p.z)
	return p

func guard_at_z(z: float) -> float:
	var factor := 0.0
	for section in Rules.kart.guarded_sections:
		if z<=float(section.front) and z>=float(section.back):
			factor = maxf(factor,smoothstep(0,1,minf(float(section.front)-z,z-float(section.back))/float(Rules.kart.guard_taper)))
	for section in Rules.kart.narrow_sections:
		var distance := maxf(0,maxf(z-float(section.front),float(section.back)-z))
		factor = maxf(factor,1.0-smoothstep(0,1,distance/float(Rules.kart.pinch_taper)))
	for fork in Rules.kart.tape_joins:
		factor *= smoothstep(0,1,absf(z-float(fork))/5.0)
	if z< -1775:
		factor = 1.0 # The final rails meet the catch tray without tapering away.
	return factor

func _ready() -> void:
	var layout: Array[Vector2] = [Vector2(0,20),Vector2(0,-45),Vector2(24,-110),Vector2(-24,-180),
		Vector2(26,-245),Vector2(0,-305),Vector2(0,-385),Vector2(-35,-430),Vector2(0,-500),
		Vector2(16,-516),Vector2(20,-525),Vector2(16,-536),Vector2(0,-550),
		Vector2(-42,-605),Vector2(-42,-655),Vector2(0,-720),Vector2(-26,-760),
		Vector2(0,-790),Vector2(0,-870),Vector2(-24,-910),Vector2(0,-950),Vector2(30,-995),
		Vector2(0,-1040),Vector2(-16,-1055),Vector2(-20,-1065),Vector2(-16,-1078),Vector2(0,-1090),
		Vector2(34,-1150),Vector2(-30,-1210),Vector2(0,-1290),
		Vector2(0,-1340),Vector2(0,-1388),Vector2(0,-1405),Vector2(0,-1420),Vector2(0,-1435),Vector2(0,-1450),Vector2(0,-1510),Vector2(40,-1570),Vector2(-40,-1630),
		Vector2(0,-1690),Vector2(0,-1710),Vector2(0,-1725),Vector2(0,-1740),Vector2(0,-1755),Vector2(0,-1770),Vector2(0,-1790)]
	var points: Array[Vector3] = []
	for p in layout:
		points.append(Vector3(p.x,height_at_z(p.y),p.y))
	# Smooth the lateral profile in track order, retaining broad bends rather than kinks.
	var raw := make_curve(points)
	var xs: Array[float] = []
	for z in range(20,-1791,-1):
		xs.append(raw.sample_baked(offset_at_z(raw,z)).x)
	for iteration in 500:
		var next := xs.duplicate()
		for i in range(2,xs.size()-2):
			next[i] = (xs[i-2]+4*xs[i-1]+6*xs[i]+4*xs[i+1]+xs[i+2])/16.0
		xs = next
	points.clear()
	for i in xs.size():
		var z := 20-i
		if i%4==0 or z in Rules.kart.tape_joins or i==xs.size()-1:
			points.append(Vector3(xs[i],height_at_z(z),z))
	curve = make_curve(points)
	length = curve.get_baked_length()
	_bake_banks()
	for z in Rules.kart.jump_z:
		gaps.append({"front_z":float(z),"back_z":float(z)-float(Rules.kart.jump_gap_length)})
	for ends: Vector2 in [Vector2(-500,-550),Vector2(-1040,-1090)]:
		branches.append(make_curve([surface_point(curve,offset_at_z(curve,ends.x)),surface_point(curve,offset_at_z(curve,ends.y))]))
	for choice in 3:
		var route_points: Array[Vector3] = []
		for p in points:
			var target := p
			if choice>0:
				var branch := branches[choice-1]
				var first := branch.sample_baked(0)
				var last := branch.sample_baked(branch.get_baked_length())
				if p.z<first.z and p.z>last.z:
					target = surface_point(branch,offset_at_z(branch,p.z))
			route_points.append(target)
		routes.append(make_curve(route_points))
	_build_road(curve,false)
	for branch in branches:
		_build_road(branch,true)
	var b := LevelBuilder.new(self)
	b.signpost(Vector3(4,height_at_z(-1048)+4,-1048),"SKY THREAD\nVery narrow tape shortcut")
	b.signpost(Vector3(4,height_at_z(-520)+4,-520),"NEEDLE'S EYE\nBalance on the sticky tape")
	for gap in gaps:
		var z: float = gap.front_z
		var approach := curve.sample_baked(curve.get_closest_offset(Vector3(0,height_at_z(z+1),z+1)))
		b.signpost(approach+Vector3(-5,3,11),"JUMP THE GAP\nA / Space")
		var marker := b.box(approach+Vector3.UP*0.03,Vector3(4.6,0.04,0.18),Color("f3c441"),[],0)
		marker.rotation.x = -atan((float(Rules.kart.start_height)-float(Rules.kart.finish_height))/(float(Rules.kart.start_z)-float(Rules.kart.end_z)))
	for section in Rules.kart.narrow_sections:
		var z: float = section.front+10
		var point := curve.sample_baked(curve.get_closest_offset(Vector3(0,height_at_z(z),z)))
		b.signpost(point+Vector3(-5,3,0),"QUICK SQUEEZE\nLT / S: brake   B / Q: charge")
	var bowl := curve.sample_baked(curve.get_closest_offset(Vector3(-42,height_at_z(-600),-600)))
	b.signpost(bowl+Vector3(-6,4,0),"BUTTON BOWL\nBanked passing bend")
	for section in Rules.kart.width_sections:
		var z: float = section.front+14
		var point := surface_point(curve,offset_at_z(curve,z))
		b.signpost(point+Vector3(-5,3,0),"OPEN EDGE\nLT / S: brake before the bend")
	_scenery(b)

static func make_curve(points: Array[Vector3]) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 1.0
	for i in points.size():
		var handle := (points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)])/6.0
		c.add_point(points[i],-handle,handle)
	return c

func tangent(c: Curve3D, s: float) -> Vector3:
	return (c.sample_baked(minf(c.get_baked_length(),s+1))-c.sample_baked(maxf(0,s-1))).normalized()

func _bake_banks() -> void:
	var raw: Dictionary = {}
	var c := Rules.kart
	for z in range(int(c.start_z),int(c.end_z)-1,-1):
		var s := offset_at_z(curve,z)
		var a := tangent(curve,maxf(0,s-8))
		var b := tangent(curve,minf(length,s+8))
		a.y = 0
		b.y = 0
		var curvature := a.normalized().signed_angle_to(b.normalized(),Vector3.UP)/16.0
		raw[z] = clampf(curvature*float(c.bank_curvature_scale),-deg_to_rad(float(c.guarded_bank_max_degrees)),deg_to_rad(float(c.guarded_bank_max_degrees)))
	for z in raw:
		var sum := 0.0
		var count := 0
		for dz in range(-int(c.bank_smoothing),int(c.bank_smoothing)+1):
			if raw.has(z+dz):
				sum += float(raw[z+dz])
				count += 1
		var mask := 1.0
		for fork in c.tape_joins:
			mask = minf(mask,clampf((absf(float(z)-float(fork))-float(c.bank_fork_clearance))/float(c.bank_fork_fade),0,1))
		for jump_z in c.jump_z:
			var distance := minf(absf(float(z)-float(jump_z)),absf(float(z)-float(jump_z)+float(c.jump_gap_length)))
			mask = minf(mask,clampf((distance-10)/10,0,1))
		bank_by_z[z] = sum/maxi(1,count)*mask*lerpf(float(c.open_bank_scale),1.0,guard_at_z(float(z)))

func bank_at_z(z: float) -> float:
	var lo := int(floorf(z))
	return lerpf(float(bank_by_z.get(lo,0)),float(bank_by_z.get(lo+1,0)),z-lo)

func road_up(c: Curve3D, s: float) -> Vector3:
	var p := c.sample_baked(s)
	var slope := slope_at_z(p.z)
	var bank := bank_at_z(p.z)
	for branch in branches:
		if p.distance_to(branch.sample_baked(branch.get_closest_offset(p)))<0.1:
			bank = 0
	var right := tangent(c,s).cross(Vector3.UP).normalized()
	return Vector3(-right.x*tan(bank),1,-slope-right.z*tan(bank)).normalized()

func nearest_road(p: Vector3) -> Vector3:
	var best := surface_point(curve,curve.get_closest_offset(p))
	for branch in branches:
		var point := surface_point(branch,branch.get_closest_offset(p))
		if p.distance_squared_to(point)<p.distance_squared_to(best):
			best = point
	return best

func has_floor_at_z(z: float) -> bool:
	for gap in gaps:
		if z<float(gap.front_z) and z>float(gap.back_z):
			return false
	return true

func lane_factor(z: float) -> float:
	return width_at_z(z)/float(Rules.kart.track_width)

func width_at_z(z: float) -> float:
	var c := Rules.kart
	var early := 1.0-smoothstep(880,980,-z)
	var base := lerpf(float(c.track_width),float(c.first_open_width),early*(1.0-guard_at_z(z)))
	var width := base
	for section in c.narrow_sections:
		var distance := maxf(0,maxf(z-float(section.front),float(section.back)-z))
		width = minf(width,lerpf(float(section.width),base,smoothstep(0,1,distance/float(c.pinch_taper))))
	for section in c.width_sections:
		var distance := maxf(0,maxf(z-float(section.front),float(section.back)-z))
		width = minf(width,lerpf(lerpf(float(section.width),maxf(float(section.width),float(c.first_open_width)),early),base,smoothstep(0,1,distance/float(c.width_taper))))
	for section in c.passing_sections:
		var distance := maxf(0,maxf(z-float(section.front),float(section.back)-z))
		if distance<12:
			width = maxf(width,lerpf(float(section.width),float(c.track_width),smoothstep(0,1,distance/float(c.width_taper))))
	return width

func _build_road(c: Curve3D, branch: bool) -> void:
	var material := LevelBuilder.tape_material().duplicate() if branch else CraftMat.wood(Color("efd5a1")).duplicate()
	material.normal_enabled = false
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var total := c.get_baked_length()
	var offsets: Array[float] = []
	for i in int(ceil(total/float(Rules.kart.mesh_step)))+1:
		offsets.append(minf(i*float(Rules.kart.mesh_step),total))
	for gap in gaps:
		for z in [gap.front_z,gap.back_z]:
			if c.sample_baked(0).z>=float(z) and c.sample_baked(total).z<=float(z):
				offsets.append(offset_at_z(c,float(z)))
	offsets.sort()
	var clean: Array[float] = []
	for offset in offsets:
		if clean.is_empty() or offset-clean.back()>0.00001:
			clean.append(offset)
	var vertices := PackedVector3Array()
	var heights: Array[float] = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails := SurfaceTool.new()
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail_faces := 0
	var strand := SurfaceTool.new()
	strand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := 7 # left/centre/right floor, two wall tops, two rim tops
	for offset in clean:
		var p := surface_point(c,offset)
		var right := tangent(c,offset).cross(Vector3.UP).normalized()
		var width := width_at_z(p.z)
		if branch:
			width = lerpf(float(Rules.kart.track_width),float(Rules.kart.shortcut_width),smoothstep(0,1,minf(offset,total-offset)/float(Rules.kart.tape_flare_length)))
		var bank := 0.0 if branch else bank_at_z(p.z)
		var wall := 0.0 if branch else float(Rules.kart.wall_height)*guard_at_z(p.z)
		heights.append(wall)
		var half := width/2
		var thick := float(Rules.kart.wall_thickness)
		var profile := [Vector2(-half,0),Vector2(0,0),Vector2(half,0),Vector2(-half,wall),Vector2(half,wall),Vector2(-half-thick,wall),Vector2(half+thick,wall)]
		for k in stride:
			var q: Vector2 = profile[k]
			var v := p+right*q.x
			v.y = height_at_z(v.z)+q.x*tan(bank)+q.y
			vertices.append(v)
			st.set_color(Color.WHITE if k<3 else Color(0.73,0.64,0.5))
			st.set_uv(Vector2(q.x,offset*0.2))
			st.add_vertex(v)
			rails.set_uv(Vector2(offset*0.3,q.y*0.3+(0.066 if k>=5 else 0.0)))
			rails.add_vertex(v)
		for side in [-1.0,1.0]:
			var q: float = float(side)*0.025
			var v := p+right*q
			v.y = height_at_z(v.z)+q*tan(bank)+0.014
			strand.add_vertex(v)
	var rail_edges: Array = []
	for i in clean.size()-1:
		var za := c.sample_baked(clean[i]).z
		var zb := c.sample_baked(clean[i+1]).z
		if not has_floor_at_z((za+zb)/2):
			continue
		for pair: Vector2i in [Vector2i(0,1),Vector2i(1,2)]:
			_quad(st,vertices,i*stride+pair.x,(i+1)*stride+pair.x,i*stride+pair.y,(i+1)*stride+pair.y)
		if heights[i]>0.001 or heights[i+1]>0.001:
			for pair: Vector2i in [Vector2i(3,0),Vector2i(2,4),Vector2i(5,3),Vector2i(4,6)]:
				_quad(st,vertices,i*stride+pair.x,(i+1)*stride+pair.x,i*stride+pair.y,(i+1)*stride+pair.y)
				_quad(rails,vertices,i*stride+pair.x,(i+1)*stride+pair.x,i*stride+pair.y,(i+1)*stride+pair.y)
				rail_faces += 1
			if heights[i]>0.05 and heights[i+1]>0.05:
				rail_edges.append([vertices[i*stride],vertices[(i+1)*stride]])
				rail_edges.append([vertices[i*stride+2],vertices[(i+1)*stride+2]])
		for index in [i*2,(i+1)*2,i*2+1,i*2+1,(i+1)*2,(i+1)*2+1]:
			strand.add_index(index)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("marble_run_surface")
	body.add_to_group("kart_wall")
	if branch:
		body.add_to_group("marble_rolling_tape")
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	collision_strips.append({"mesh":mesh,"rail_edges":rail_edges})
	if rail_faces>0:
		rails.generate_normals()
		var rail_view := MeshInstance3D.new()
		rail_view.mesh = rails.commit()
		rail_view.material_override = rail_material()
		# Hide the rail faces of the floor's visible mesh, while collision remains connected.
		var floor_view := SurfaceTool.new()
		floor_view.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in vertices.size():
			floor_view.set_uv(Vector2(float(i%stride-1)*0.5,clean[i/stride]*0.2))
			floor_view.add_vertex(vertices[i])
		for i in clean.size()-1:
			if has_floor_at_z((c.sample_baked(clean[i]).z+c.sample_baked(clean[i+1]).z)/2):
				for pair: Vector2i in [Vector2i(0,1),Vector2i(1,2)]:
					_quad(floor_view,vertices,i*stride+pair.x,(i+1)*stride+pair.x,i*stride+pair.y,(i+1)*stride+pair.y)
		floor_view.generate_normals()
		mi.mesh = floor_view.commit()
		body.add_child(rail_view)
	strand.generate_normals()
	var line := MeshInstance3D.new()
	line.mesh = strand.commit()
	line.material_override = CraftMat.felt(Color("ac4543"))
	add_child(line)
	if not branch:
		var b := LevelBuilder.new(self)
		for offset in range(0,int(total),35):
			var p := surface_point(c,offset)
			if not has_floor_at_z(p.z):
				continue
			for side in [-1.0,1.0]:
				var lateral: float = float(side)*(width_at_z(p.z)/2-0.2)
				var foot := p+tangent(c,offset).cross(Vector3.UP).normalized()*lateral
				foot.y = height_at_z(foot.z)+lateral*tan(bank_at_z(p.z))
				var support_h := 8+foot.y-height_at_z(foot.z)
				b.box(foot-Vector3(0,support_h/2,0),Vector3(0.4,support_h,0.4),Color("a88252"),[],0)

func _quad(st: SurfaceTool, vertices: PackedVector3Array, a: int, b: int, c: int, d: int) -> void:
	for tri: Vector3i in [Vector3i(a,b,c),Vector3i(c,b,d)]:
		if (vertices[tri.y]-vertices[tri.x]).cross(vertices[tri.z]-vertices[tri.x]).length_squared()>0.000000001:
			st.add_index(tri.x)
			st.add_index(tri.y)
			st.add_index(tri.z)

func open_fraction() -> float:
	var open := 0
	var count := 0
	for i in range(1,int(length)):
		var z := curve.sample_baked(i).z
		if has_floor_at_z(z):
			count += 1
			if guard_at_z(z)<0.01:
				open += 1
	return float(open)/maxi(1,count)

func rail_seams_connected() -> bool:
	var checked := 0
	for strip in collision_strips:
		var arrays: Array = strip.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		# Normal generation may split indices for lighting; physical positions must coincide.
		var positions: Dictionary = {}
		var canonical: Array[int] = []
		for v in verts:
			if not positions.has(v):
				positions[v] = positions.size()
			canonical.append(int(positions[v]))
		var counts: Dictionary = {}
		for i in range(0,indices.size(),3):
			for pair: Vector2i in [Vector2i(canonical[indices[i]],canonical[indices[i+1]]),Vector2i(canonical[indices[i+1]],canonical[indices[i+2]]),Vector2i(canonical[indices[i+2]],canonical[indices[i]])]:
				var key := Vector2i(mini(pair.x,pair.y),maxi(pair.x,pair.y))
				counts[key] = int(counts.get(key,0))+1
		for edge in strip.rail_edges:
			if not positions.has(edge[0]) or not positions.has(edge[1]):
				return false
			var a: int = positions[edge[0]]
			var b: int = positions[edge[1]]
			var key := Vector2i(mini(a,b),maxi(a,b))
			if int(counts.get(key,0))<2:
				return false
			checked += 1
	return checked>100

func _scenery(b: LevelBuilder) -> void:
	# Workshop graph paper becomes a felt sewing table; all props sit outside the road.
	for z in range(0, 1801, 90):
		var s := curve.get_closest_offset(Vector3(0,0,-z))
		var p := curve.sample_baked(s)
		var blend := clampf(float(z)/1600.0, 0, 1)
		var paper := Color("daeaf0").lerp(Color("5e9877"), blend)
		var board := b.box(Vector3(p.x,p.y-8.5,-z), Vector3(250,0.5,95), paper, [], 0)
		var mi := board.get_child(1) as MeshInstance3D
		mi.material_override = CraftMat.felt(paper) if z > 850 else CraftMat.pattern()
		if z < 850:
			for line in range(-100,101,10):
				b.box(Vector3(p.x+line,p.y-8.23,-z),Vector3(0.07,0.03,90),Color("8eb8c6"),[],0)
			for line in range(-40,41,10):
				b.box(Vector3(p.x,p.y-8.23,-z+line),Vector3(240,0.03,0.07),Color("8eb8c6"),[],0)
		for side in [-1.0,1.0]:
			var prop := Vector3(p.x+side*24,p.y-8.1,-z)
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
	var finish_bar := b.box(Vector3(0,17.5,-1765),Vector3(13,2,0.3),Color("30b6bb"),[],0)
	(finish_bar.get_child(1) as MeshInstance3D).material_override = CraftMat.felt(Color("30b6bb"))
	for child in finish_bar.get_children().slice(2):
		child.queue_free()
	b.signpost(Vector3(0,18,-1764),"FINISH")

static func rail_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://art/textures/Wood096/Wood096_1K-JPG_Color.jpg")
	material.roughness_texture = preload("res://art/textures/Wood096/Wood096_1K-JPG_Roughness.jpg")
	material.normal_texture = preload("res://art/textures/Wood096/Wood096_1K-JPG_NormalGL.jpg")
	material.normal_enabled = true
	material.normal_scale = 0.3
	material.roughness = 0.75
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
