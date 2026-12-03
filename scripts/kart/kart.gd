class_name ReelKart
extends CharacterBody3D
## Explicit fixed-tick controller, shared by every racer. The race owns tick order.
signal perfect
var track: KartTrack
var speed: float = 0.0
var heading: float = 0.0
var boost_left: float = 0.0
var boost_cap: float = 0.0
var drift_time: float = 0.0
var tap_age: float = 100.0
var hit_age: float = 100.0
var wall_wait: float = 0.0
var bump_wait: float = 0.0
var hit_normal := Vector3.ZERO
var progress: float = 0.0
var finish_tick: int = 0
var recoveries: int = 0
var perfects: int = 0
var wall_hits: int = 0
var recent_perfect: float = 100.0
var thread_color := Color("22b5be")
var visual: Node3D
var glow: MeshInstance3D
var crack: AudioStreamPlayer3D
var wheels: Array[Node3D] = []

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1 # Bumps between reels are resolved symmetrically by the race.
	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = float(Rules.kart.body_radius)
	capsule.height = maxf(float(Rules.kart.body_height), capsule.radius * 2.0)
	cs.shape = capsule
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var builder := LevelBuilder.new(visual)
	builder.box(Vector3(0, -0.12, 0), Vector3(1.3, 0.3, 1.9), Color("e5ba75"), [], 0)
	# Four horizontal cotton reels; raised wooden rims and visibly wound thread.
	for x in [-0.8, 0.8]:
		for z in [-0.65, 0.65]:
			var wheel := Node3D.new()
			visual.add_child(wheel)
			wheel.position = Vector3(x, -0.15, z)
			wheel.rotation.z = PI / 2
			LevelBuilder.decor_spool(wheel, Vector3(0, -0.22, 0), 0.48, 0.44, thread_color)
			wheels.append(wheel)
	LevelBuilder.decor_spool(visual, Vector3(0, 0.05, 0.5), 0.5, 0.5, thread_color)
	builder.box(Vector3(0, 0.25, -0.7), Vector3(0.9, 0.12, 0.12), Color("735132"), [], 0)
	glow = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.1
	sphere.height = 2.2
	glow.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 0.88, 0.35, 0.3)
	glow.material_override = mat
	add_child(glow)
	glow.visible = false
	crack = AudioStreamPlayer3D.new()
	crack.stream = preload("res://audio/sfx/crack.wav")
	crack.max_distance = 65
	add_child(crack)

func forward() -> Vector3:
	return Vector3(sin(heading), 0, -cos(heading))

func reset_at(s: float, side: float = 0.0) -> void:
	progress = s
	var t := track.tangent(track.curve, s)
	position = track.curve.sample_baked(s) + t.cross(Vector3.UP) * side + Vector3.UP * float(Rules.kart.body_center_height)
	heading = atan2(t.x, -t.z)
	velocity = Vector3.ZERO
	speed = 0
	boost_left = 0
	drift_time = 0
	tap_age = 100
	hit_age = 100
	recent_perfect = 100
	wall_wait = 0
	bump_wait = 0
	finish_tick = 0
	recoveries = 0
	perfects = 0
	wall_hits = 0
	visual.rotation.y = -heading

func recover() -> void:
	if "--autotest-level" in OS.get_cmdline_user_args():
		print("KART RECOVERY at ",position," progress=",progress)
	var t := track.tangent(track.curve, progress)
	position = track.curve.sample_baked(progress) + Vector3.UP * float(Rules.kart.body_center_height)
	heading = atan2(t.x, -t.z)
	speed = maxf(float(Rules.kart.recovery_min_speed), absf(speed) * float(Rules.kart.recovery_speed_keep))
	velocity = t * speed
	boost_left = 0
	recoveries += 1

func _perfect(n: Vector3) -> void:
	boost_left = float(Rules.kart.rebound_boost_time)
	boost_cap = float(Rules.kart.boost_speed)
	speed = float(Rules.kart.boost_speed)
	var out := (forward() + n * 0.3).normalized()
	if out.dot(n) < 0.1:
		out = forward().bounce(n).normalized()
	heading = atan2(out.x, -out.z)
	velocity.x = out.x * speed
	velocity.z = out.z * speed
	perfects += 1
	recent_perfect = 0
	tap_age = 100
	hit_age = 100
	crack.play()
	perfect.emit()

func step(f: KartInput, dt: float) -> void:
	var c := Rules.kart
	tap_age += dt
	hit_age += dt
	recent_perfect += dt
	wall_wait = maxf(0, wall_wait - dt)
	bump_wait = maxf(0, bump_wait - dt)
	boost_left = maxf(0, boost_left - dt)
	if f.recover:
		recover()
	if f.tap:
		tap_age = 0
		if hit_age <= float(Rules.physics.marble.rebound.tap_window_after):
			_perfect(hit_normal)
	var limit := boost_cap if boost_left > 0 else float(c.top_speed)
	if f.brake > 0:
		speed = move_toward(speed, -float(c.reverse_speed), float(c.brake_deceleration) * f.brake * dt)
	elif f.go > 0:
		speed = move_toward(speed, limit, float(c.acceleration) * f.go * dt)
	else:
		speed = move_toward(speed, 0, float(c.coast_deceleration) * dt)
	if f.drift and absf(speed) > float(c.minimum_steer_speed):
		drift_time += dt
	elif drift_time > 0:
		if drift_time >= float(c.drift_min_time):
			if boost_left <= 0:
				boost_cap = float(c.drift_boost_speed)
			boost_left = maxf(boost_left, float(c.drift_boost_time) * minf(1, drift_time / float(c.drift_charge_time)))
			speed = maxf(speed, float(c.drift_boost_speed))
		drift_time = 0
	var steering := float(c.turn_rate) * (float(c.drift_turn_multiplier) if f.drift else 1.0)
	heading += clampf(f.steer, -1, 1) * steering * dt * clampf(speed / float(c.minimum_steer_speed), -1, 1)
	var desired := forward() * speed
	var grip := float(c.drift_grip) if f.drift else float(c.grip)
	velocity.x = move_toward(velocity.x, desired.x, grip * limit * dt)
	velocity.z = move_toward(velocity.z, desired.z, grip * limit * dt)
	velocity.y -= float(c.gravity) * dt
	var motion := velocity * dt
	for iteration in 3:
		var hit := move_and_collide(motion)
		if hit == null:
			break
		var n := hit.get_normal()
		var body := hit.get_collider()
		if n.y > 0.6:
			if body.is_in_group("jelly") and velocity.y < 0:
				velocity.y = float(c.jelly_launch_speed)
			else:
				velocity.y = maxf(0, velocity.y)
		elif absf(n.y) < 0.4 and wall_wait <= 0:
			wall_hits += 1
			wall_wait = float(c.wall_cooldown)
			var flat := Vector3(n.x, 0, n.z).normalized()
			var bounced := forward().bounce(flat).normalized()
			heading = atan2(bounced.x, -bounced.z)
			if not body.is_in_group("felt"):
				hit_normal = flat
				hit_age = 0
				if tap_age <= float(Rules.physics.marble.rebound.tap_window_before):
					_perfect(flat)
				else:
					speed = maxf(float(c.wall_min_speed), absf(speed) * float(c.wall_speed_keep))
			else:
				hit_age = 100
				var slide := forward().slide(flat).normalized()
				heading = atan2(slide.x, -slide.z)
				speed *= float(c.wall_speed_keep)
			velocity.x = forward().x * speed
			velocity.z = forward().z * speed
		motion = hit.get_remainder().slide(n)
	var nearest := track.curve.get_closest_offset(position)
	# The route is monotonic: branches map naturally to main-route progress.
	progress = maxf(progress, nearest)
	var road := track.nearest_road(position)
	if position.y < road.y - float(c.fall_depth) or Vector2(position.x - road.x, position.z - road.z).length() > float(c.offroad_distance):
		recover()
	visual.rotation.y = -heading
	visual.rotation.z = -f.steer * minf(absf(speed) / limit, 1) * (0.12 if f.drift else 0.05)
	for wheel in wheels:
		wheel.rotate_y(speed * dt / 0.48)
	glow.visible = recent_perfect < 0.18
