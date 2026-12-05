class_name ReelKart
extends CharacterBody3D
## A force-steered rolling marble. No path following or heading correction in this controller.
var track: KartTrack
var speed := 0.0
var heading := 0.0
var jump_pulse_left := 0.0
var impact_count := 0
var jump_repel_hits := 0
var last_safe_progress := 0.0
var safe_position := Vector3.ZERO
var safe_heading := 0.0
var wall_wait := 0.0
var bump_wait := 0.0
var progress := 0.0
var finish_tick := 0
var recoveries := 0
var wall_hits := 0
var last_wall_normal := Vector3.ZERO
var jumps := 0
var air_time := 0.0
var jump_buffer := 0.0
var ground_age := 100.0
var min_height := INF
var max_height := -INF
var thread_color := Color("22b5be")
var visual: Node3D
var orb: Node3D
var jump_ring: MeshInstance3D
var jump_glow: StandardMaterial3D
var jump_sound: AudioStreamPlayer3D
var crack: AudioStreamPlayer3D
var supporting_body: Node
var spin_velocity := Vector3.ZERO

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	floor_snap_length = float(Rules.kart.floor_snap)
	floor_constant_speed = false
	floor_stop_on_slope = false
	floor_block_on_wall = false
	wall_min_slide_angle = 0
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = float(Rules.kart.body_radius)
	cs.shape = shape
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	orb = Node3D.new()
	visual.add_child(orb)
	var sphere := SphereMesh.new()
	sphere.radius = shape.radius
	sphere.height = shape.radius*2
	var shell := MeshInstance3D.new()
	shell.mesh = sphere
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(thread_color.lightened(0.28),0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.025
	glass.metallic_specular = 0.7
	glass.refraction_enabled = true
	glass.refraction_scale = 0.045
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	glass.clearcoat_roughness = 0.025
	shell.material_override = glass
	orb.add_child(shell)
	# Three twisting cat's-eye ribbons sit inside the glass, with no external bands.
	for blade in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 49:
			var t := float(i)/48*2-1
			var angle := float(blade)*TAU/3+t*2.3
			var radial := Vector3(cos(angle),0,sin(angle))
			var half := sqrt(maxf(0,1-t*t))*shape.radius*0.67
			for side in [-1.0,1.0]:
				st.add_vertex(Vector3(0,t*shape.radius*0.9,0)+radial*half*float(side))
		for i in 48:
			for index in [i*2,i*2+2,i*2+1,i*2+1,i*2+2,i*2+3]:
				st.add_index(index)
		st.generate_normals()
		var ribbon := MeshInstance3D.new()
		ribbon.mesh = st.commit()
		var pigment := StandardMaterial3D.new()
		pigment.albedo_color = thread_color.darkened(0.18) if blade<2 else thread_color.lightened(0.42)
		pigment.roughness = 0.22
		pigment.cull_mode = BaseMaterial3D.CULL_DISABLED
		ribbon.material_override = pigment
		orb.add_child(ribbon)
	jump_ring = MeshInstance3D.new()
	var pulse := TorusMesh.new()
	pulse.inner_radius = 0.94
	pulse.outer_radius = 1.0
	jump_ring.mesh = pulse
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("b5f8ff")
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.emission_enabled = true
	glow.emission = Color("6dd9ef")
	jump_glow = glow
	jump_ring.material_override = glow
	add_child(jump_ring)
	jump_ring.visible = false
	crack = AudioStreamPlayer3D.new()
	crack.stream = preload("res://audio/sfx/marble-impact.wav")
	crack.max_distance = 45
	crack.volume_db = -12
	crack.unit_size = 10
	add_child(crack)
	jump_sound = AudioStreamPlayer3D.new()
	jump_sound.stream = preload("res://audio/sfx/marble-jump-pulse.wav")
	jump_sound.max_distance = 38
	jump_sound.unit_size = 10
	jump_sound.volume_db = -13
	add_child(jump_sound)

func forward() -> Vector3:
	return Vector3(sin(heading),0,-cos(heading))

func _road_up(s: float) -> Vector3:
	return track.road_up(track.curve,s)

func reset_at(s: float, side: float = 0.0) -> void:
	progress = s
	last_safe_progress = s
	var t := track.tangent(track.curve,s)
	position = track.surface_point(track.curve,s) + t.cross(Vector3.UP).normalized()*side + _road_up(s)*float(Rules.kart.body_center_height)
	heading = atan2(t.x,-t.z)
	safe_position = position
	safe_heading = heading
	velocity = Vector3.ZERO
	# Clear CharacterBody's previous floor/platform state before replaying a grid.
	collision_mask = 0
	move_and_slide()
	collision_mask = 1
	speed = 0
	supporting_body = null
	jump_pulse_left = 0
	impact_count = 0
	jump_repel_hits = 0
	wall_wait = 0
	bump_wait = 0
	finish_tick = 0
	recoveries = 0
	wall_hits = 0
	last_wall_normal = Vector3.ZERO
	jumps = 0
	jump_buffer = 0
	air_time = 0
	ground_age = 100
	min_height = position.y
	max_height = position.y
	visual.scale = Vector3.ONE
	visual.rotation = Vector3.ZERO
	spin_velocity = Vector3.ZERO
	orb.basis = Basis.IDENTITY
	jump_ring.visible = false
	crack.stop()
	jump_sound.stop()

func recover() -> void:
	if "--trace" in OS.get_cmdline_user_args():
		print("MARBLE RECOVERY at ",position," progress=",progress)
	progress = last_safe_progress
	position = safe_position
	heading = safe_heading
	velocity = forward()*maxf(float(Rules.kart.recovery_min_speed),speed*float(Rules.kart.recovery_speed_keep))
	jump_pulse_left = 0
	jump_buffer = 0
	ground_age = 100
	recoveries += 1
	crack.stop()
	jump_sound.stop()
	spin_velocity = Vector3.ZERO
	jump_ring.visible = false

func step(f: KartInput, dt: float) -> void:
	var c := Rules.kart
	var marble: Dictionary = Rules.physics.marble
	wall_wait = maxf(0,wall_wait-dt)
	bump_wait = maxf(0,bump_wait-dt)
	jump_pulse_left = maxf(0,jump_pulse_left-dt)
	jump_buffer = maxf(0,jump_buffer-dt)
	ground_age += dt
	if f.recover:
		recover()
	var grounded := is_on_floor()
	var n := get_floor_normal() if grounded else Vector3.UP
	if grounded:
		ground_age = 0
		air_time = 0
	else:
		air_time += dt
	if f.jump:
		jump_buffer = float(Rules.physics.foot.jump_buffer)
	var wish := Vector3(f.move.x,0,f.move.y).limit_length(1)
	var force := wish*float(c.steer_acceleration)+forward()*f.throttle*float(c.accelerate_force)
	if grounded:
		# CharacterBody clears grounded vertical speed; restore the slope tangent without losing horizontal momentum.
		velocity.y = -(n.x*velocity.x+n.z*velocity.z)/maxf(n.y,0.1)
		var gravity := (Vector3.DOWN*Rules.gravity_up).slide(n)
		velocity += (gravity*float(marble.slope_gain)+force.slide(n))*dt
		var drag := float(c.rolling_resistance)+float(c.rolling_drag)*velocity.length_squared()
		if is_instance_valid(supporting_body) and supporting_body.is_in_group("marble_finish_tray"):
			drag += float(c.finish_tray_drag)
		velocity = velocity.move_toward(Vector3.ZERO,drag*dt)
	else:
		velocity += force*float(c.air_control)*dt
		velocity.y -= (Rules.gravity_up if velocity.y>0 else Rules.gravity_down)*dt
	if f.brake>0:
		velocity = velocity.move_toward(Vector3.ZERO,float(c.brake_deceleration)*f.brake*(1.0 if grounded else float(c.air_control))*dt)
	if jump_buffer>0 and ground_age<=float(Rules.physics.foot.coyote_time):
		velocity.y = sqrt(2*Rules.gravity_up*float(c.jump_height))
		jump_buffer = 0
		ground_age = 100
		grounded = false
		air_time = dt
		jumps += 1
		jump_pulse_left = float(c.jump_pulse_duration)
		jump_sound.play()
	var horizontal := Vector2(velocity.x,velocity.z)
	if horizontal.length()>float(c.boost_speed):
		horizontal = horizontal.normalized()*float(c.boost_speed)
		velocity.x = horizontal.x
		velocity.z = horizontal.y
	var before := position
	var incoming := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for contact in hit.get_collision_count():
			var normal := hit.get_normal(contact)
			var body := hit.get_collider(contact)
			if normal.y>0.6 and body.is_in_group("jelly") and incoming.y<0:
				velocity.y = sqrt(2*Rules.gravity_up*float(Rules.physics.surfaces.jelly.min_apex))
				air_time = dt
			elif absf(normal.y)<0.45:
				var audible := wall_wait<=0
				if audible:
					wall_wait = float(c.wall_cooldown)
					wall_hits += 1
				var wall_n := Vector3(normal.x,0,normal.z).normalized()
				last_wall_normal = wall_n
				var incoming_flat := Vector3(incoming.x,0,incoming.z)
				var bounce := incoming_flat.slide(wall_n)
				if not body.is_in_group("felt") and body.is_in_group("marble_run_surface"):
					# Rails guide tangential motion without a head-on speed wipe at each facet.
					var along := wall_n.cross(Vector3.UP).normalized()
					if along.dot(incoming_flat)<0:
						along = -along
					bounce = along*incoming_flat.length()*float(c.rail_speed_keep)+wall_n*float(c.rail_inward_speed)
					if audible:
						play_impact(maxf(0,-incoming_flat.dot(wall_n)))
				elif not body.is_in_group("felt") and not body.is_in_group("marble_start_gate"):
					bounce += wall_n*maxf(float(c.wall_min_outward_speed),absf(incoming_flat.dot(wall_n))*float(marble.rebound.passive_restitution))
					if audible:
						play_impact(maxf(0,-incoming_flat.dot(wall_n)))
				velocity.x = bounce.x
				velocity.z = bounce.z
	speed = Vector2(velocity.x,velocity.z).length()
	if speed>0.2:
		heading = atan2(velocity.x,-velocity.z)
	progress = maxf(progress,track.curve.get_closest_offset(position))
	var road := track.nearest_road(position)
	if finish_tick==0 and ((not is_on_floor() and position.y<road.y-float(c.fall_depth)) or Vector2(position.x-road.x,position.z-road.z).length()>float(c.offroad_distance)):
		recover()
	if is_on_floor() and track.has_floor_at_z(position.z):
		var approach := false
		for gap in track.gaps:
			approach = approach or (position.z>float(gap.front_z) and position.z<float(gap.front_z)+6)
		if not approach:
			last_safe_progress = progress
			var centre := track.nearest_road(position)
			safe_position = centre+get_floor_normal()*float(c.body_center_height)
			var t := track.tangent(track.curve,track.curve.get_closest_offset(centre))
			safe_heading = atan2(t.x,-t.z)
	var pulse := clampf(jump_pulse_left/float(c.jump_pulse_duration),0,1)
	visual.scale = Vector3.ONE.lerp(Vector3(1.04,0.96,1.04),pulse)
	jump_ring.visible = jump_pulse_left>0
	jump_ring.scale = Vector3.ONE*lerpf(float(c.jump_repel_radius),float(c.body_radius),pulse)
	jump_ring.position.y = -0.2
	jump_glow.albedo_color = Color(0.65,0.96,1.0,pulse*0.8)
	# Rolling orientation is independent of steering yaw. A bank supplies the contact
	# normal; airborne marbles retain their last angular velocity until landing.
	var travel := position-before
	if is_on_floor():
		var tangent_travel := travel.slide(get_floor_normal())
		spin_velocity = get_floor_normal().cross(tangent_travel)/maxf(dt,0.00001)/float(c.body_radius) if travel.length()<2.0 else Vector3.ZERO
	if spin_velocity.length()>0.001:
		orb.basis = (Basis(spin_velocity.normalized(),spin_velocity.length()*dt)*orb.basis).orthonormalized()
	min_height = minf(min_height,position.y)
	max_height = maxf(max_height,position.y)
	# Floor snap contacts are not guaranteed to appear in the slide-collision list.
	supporting_body = null
	if is_on_floor():
		var query := PhysicsRayQueryParameters3D.create(global_position,global_position-get_floor_normal()*(float(c.body_radius)+0.2),1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			supporting_body = hit.collider

func play_impact(closing_speed: float) -> bool:
	var c := Rules.kart
	if closing_speed<float(c.impact_min_speed):
		return false
	var strength := clampf((closing_speed-float(c.impact_min_speed))/(float(c.impact_full_speed)-float(c.impact_min_speed)),0,1)
	crack.volume_db = lerpf(float(c.impact_min_db),float(c.impact_max_db),sqrt(strength))
	crack.pitch_scale = 0.96+0.04*float(impact_count%3)
	crack.play()
	impact_count += 1
	return true
