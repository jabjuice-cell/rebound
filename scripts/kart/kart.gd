class_name ReelKart
extends CharacterBody3D
## Legacy class name. A rolling marble, with the game's shared Marble movement rules.
var track: KartTrack
var speed := 0.0
var heading := 0.0
var boost_left := 0.0
var drift_time := 0.0
var drift_amount := 0.0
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
var skid: MarbleSkid
var crack: AudioStreamPlayer3D

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	floor_snap_length = float(Rules.kart.floor_snap)
	floor_constant_speed = true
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
	glass.albedo_color = Color(thread_color.lightened(0.45),0.32)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.12
	glass.metallic_specular = 0.8
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	shell.material_override = glass
	orb.add_child(shell)
	var core := MeshInstance3D.new()
	core.mesh = sphere
	core.scale = Vector3.ONE*0.84
	var color := StandardMaterial3D.new()
	color.albedo_color = thread_color
	color.roughness = 0.25
	color.metallic = 0.15
	core.material_override = color
	orb.add_child(core)
	for i in 3:
		var band := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = shape.radius*0.82
		ring.outer_radius = shape.radius*0.98
		band.mesh = ring
		var mat := StandardMaterial3D.new()
		mat.albedo_color = thread_color.lightened(0.65) if i%2==0 else Color("f7cf58")
		mat.roughness = 0.2
		band.material_override = mat
		band.rotation = Vector3(0.65*i,0.45*i,0.65)
		orb.add_child(band)
	skid = MarbleSkid.new()
	add_child(skid)
	crack = AudioStreamPlayer3D.new()
	crack.stream = preload("res://audio/sfx/crack.wav")
	crack.max_distance = 45
	crack.volume_db = -16
	add_child(crack)

func forward() -> Vector3:
	return Vector3(sin(heading),0,-cos(heading))

func _road_up(s: float) -> Vector3:
	var t := track.tangent(track.curve,s)
	return t.cross(Vector3.UP).normalized().cross(t).normalized()

func reset_at(s: float, side: float = 0.0) -> void:
	progress = s
	var t := track.tangent(track.curve,s)
	position = track.curve.sample_baked(s) + t.cross(Vector3.UP).normalized()*side + _road_up(s)*float(Rules.kart.body_center_height)
	heading = atan2(t.x,-t.z)
	velocity = Vector3.ZERO
	# Clear CharacterBody's previous floor/platform state before replaying a grid.
	collision_mask = 0
	move_and_slide()
	collision_mask = 1
	speed = 0
	boost_left = 0
	drift_time = 0
	drift_amount = 0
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
	visual.rotation = Vector3(0,-heading,0)
	orb.basis = Basis.IDENTITY
	skid.reset()

func recover() -> void:
	if "--trace" in OS.get_cmdline_user_args():
		print("MARBLE RECOVERY at ",position," progress=",progress)
	var t := track.tangent(track.curve,progress)
	position = track.curve.sample_baked(progress) + _road_up(progress)*float(Rules.kart.body_center_height)
	heading = atan2(t.x,-t.z)
	velocity = t*maxf(float(Rules.kart.recovery_min_speed),speed*float(Rules.kart.recovery_speed_keep))
	boost_left = 0
	jump_buffer = 0
	ground_age = 100
	recoveries += 1
	skid.reset()

func step(f: KartInput, dt: float) -> void:
	var c := Rules.kart
	var marble: Dictionary = Rules.physics.marble
	var steering: Dictionary = marble.steering
	wall_wait = maxf(0,wall_wait-dt)
	bump_wait = maxf(0,bump_wait-dt)
	boost_left = maxf(0,boost_left-dt)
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
	var flat := Vector3(velocity.x,0,velocity.z)
	var wish := Vector3(f.move.x,0,f.move.y).limit_length(1.0)
	var drifting := f.drift and flat.length()>float(c.minimum_drift_speed)
	if drifting and grounded:
		drift_time += dt
	elif not f.drift and drift_time>0:
		if drift_time>=float(c.drift_min_time):
			boost_left = float(c.drift_boost_time)*minf(1,drift_time/float(c.drift_charge_time))
			flat = flat.normalized()*maxf(flat.length(),float(c.drift_boost_speed))
		drift_time = 0
	var limit := float(c.drift_boost_speed) if boost_left>0 else float(c.top_speed)
	var strength := 1.0 if grounded else float(c.air_control)
	if wish.length()>0.1:
		var current_speed := flat.length()
		if current_speed>0.5:
			var dir := flat/current_speed
			var angle := dir.signed_angle_to(wish.normalized(),Vector3.UP)
			if absf(angle)>deg_to_rad(float(steering.brake_angle_deg)):
				current_speed = maxf(0,current_speed-float(steering.brake_decel)*strength*dt)
			else:
				var turn := float(steering.turn_rate)*strength*(float(c.drift_turn_multiplier) if drifting else 1.0)*dt
				dir = dir.rotated(Vector3.UP,clampf(angle,-turn,turn))
			flat = dir*current_speed
		if flat.length()<limit*wish.length():
			flat += wish*float(marble.roll_accel)*strength*dt
	elif grounded and absf(n.y-1.0)<0.02:
		flat = flat.move_toward(Vector3.ZERO,float(steering.coast_decel)*dt)
	velocity.x = flat.x
	velocity.z = flat.z
	if grounded:
		var along := Vector3.DOWN*Rules.gravity_up
		along -= n*along.dot(n)
		velocity += along*float(marble.slope_gain)*dt
		if jump_buffer>0 and ground_age<=float(Rules.physics.foot.coyote_time):
			velocity.y = Rules.jump_velocity
			jump_buffer = 0
			ground_age = 100
			grounded = false
			air_time = dt
			jumps += 1
			crack.play()
	else:
		velocity.y -= (Rules.gravity_up if velocity.y>0 else Rules.gravity_down)*dt
	# Gravity still presses a grounded ball onto the curved floor.
	if grounded:
		velocity -= n*Rules.gravity_up*dt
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
		var normal := hit.get_normal()
		var body := hit.get_collider()
		if normal.y>0.6 and body.is_in_group("jelly") and incoming.y<0:
			velocity.y = sqrt(2*Rules.gravity_up*float(Rules.physics.surfaces.jelly.min_apex))
			air_time = dt
		elif absf(normal.y)<0.45 and wall_wait<=0:
			wall_wait = float(c.wall_cooldown)
			wall_hits += 1
			var wall_n := Vector3(normal.x,0,normal.z).normalized()
			last_wall_normal = wall_n
			var incoming_flat := Vector3(incoming.x,0,incoming.z)
			var bounce := incoming_flat.slide(wall_n)
			if not body.is_in_group("felt"):
				bounce += wall_n*maxf(float(c.wall_min_outward_speed),absf(incoming_flat.dot(wall_n))*float(marble.rebound.passive_restitution))
				crack.play()
			velocity.x = bounce.x
			velocity.z = bounce.z
	speed = Vector2(velocity.x,velocity.z).length()
	if speed>0.2:
		heading = atan2(velocity.x,-velocity.z)
	progress = maxf(progress,track.curve.get_closest_offset(position))
	var road := track.nearest_road(position)
	if position.y<road.y-float(c.fall_depth) or Vector2(position.x-road.x,position.z-road.z).length()>float(c.offroad_distance):
		recover()
	var stretch: Array = c.drift_shape
	drift_amount = move_toward(drift_amount,1.0 if drifting else 0.0,float(c.drift_response)*dt)
	visual.scale = Vector3.ONE.lerp(Vector3(stretch[0],stretch[1],stretch[2]),drift_amount)
	visual.rotation.y = -heading
	var travel := position-before
	if travel.length()>0.001 and travel.length()<2.0:
		var local_axis := visual.basis.inverse()*(Vector3.UP.cross(travel).normalized())
		if local_axis.length()>0.001:
			orb.rotate(local_axis.normalized(),travel.length()/float(c.body_radius))
		orb.basis = orb.basis.orthonormalized()
	var floor_n := get_floor_normal() if is_on_floor() else Vector3.UP
	skid.step(drifting and is_on_floor(),position-floor_n*float(c.body_radius)+floor_n*0.035,forward().cross(floor_n).normalized(),dt)
	min_height = minf(min_height,position.y)
	max_height = maxf(max_height,position.y)
