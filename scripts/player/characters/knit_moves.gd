extends Node3D
## Knit has no controllable ball or dash. The small yarn ball exists only during traversal.
const Strand = preload("res://scripts/player/characters/traversal_strand.gd")
enum State { WALK, AIM, SPEAR, EYE, GUIDES, RAVEL, UNRAVEL, PULL }
var p
var state := State.WALK
var yarn_left := 0.0
var _cfg: Dictionary
var _origin := Transform3D.IDENTITY
var _origin_facing := Vector3.FORWARD
var _path: Array = []
var _targets: Array = []
var _guide: Node3D
var _next_guide: Node3D
var _projectile_velocity := Vector3.ZERO
var _aim_origin := Vector3.ZERO
var _aim_direction := Vector3.FORWARD
var _elapsed := 0.0
var _ravel_clock := 0.0
var reconstructing := false
var _rebuild_materials: Array = []
var _rebuild_threads: Array = []
const ReconstructionShader = preload("res://shaders/knit_reconstruct.gdshader")
var _ball: MeshInstance3D
var _needle: Node3D
var _strand: MeshInstance3D
var _preview: MeshInstance3D
var _thread_shape := SphereShape3D.new()
var returned := false
var last_result := ""
var _rt_previous := false
var _entry_armed := true
var _aim_skeleton: Skeleton3D
var _aim_heading := Vector3.FORWARD
var _aim_pitch := 0.0
var _thread_direction := Vector3.FORWARD
var _source_model: Node3D
var _ground_thread := false
var _aim_bank := 0.0
var _needle_position := Vector3.ZERO
var _attachment_point := Vector3.ZERO
var _attachment_exit := Vector3.ZERO
var _cast_authorized := false
var _cast_path: Array = []
var _cast_distance := 0.0
var _trace_distance := 0.0
var _trace_points: Array = []
var _spear_hand: BoneAttachment3D

func setup(owner_player) -> void:
	p = owner_player
	_cfg = Rules.physics.characters.knit.yarn
	_thread_shape.radius = float(_cfg.thread_radius)
	_ball = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1
	_ball.mesh = sphere
	var yarn := StandardMaterial3D.new()
	yarn.albedo_color = p.yarn_col
	yarn.roughness = 1
	yarn.albedo_texture = load("res://art/textures/Embroidery/wool_light.jpg")
	_ball.material_override = yarn
	add_child(_ball)
	_build_source_ball()
	_needle = Node3D.new()
	add_child(_needle)
	_needle.scale = Vector3.ONE * float(_cfg.needle_scale)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("b6d7e1")
	steel.metallic = 0.8
	steel.roughness = 0.2
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.035
	shaft.bottom_radius = 0.045
	shaft.height = 1.7
	var body := MeshInstance3D.new()
	body.mesh = shaft
	body.material_override = steel
	_needle.add_child(body)
	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0
	cone.bottom_radius = 0.045
	cone.height = 0.3
	tip.mesh = cone
	tip.material_override = steel
	tip.position.y = 1
	_needle.add_child(tip)
	var eye := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.065
	torus.outer_radius = 0.1
	eye.mesh = torus
	eye.material_override = steel
	eye.position.y = -0.9
	eye.rotation.x = PI * 0.5
	_needle.add_child(eye)
	_strand = Strand.new()
	_preview = Strand.new()
	add_child(_strand)
	add_child(_preview)
	_strand.top_level = true
	_strand.global_transform = Transform3D.IDENTITY
	_preview.top_level = true
	_preview.global_transform = Transform3D.IDENTITY
	reset()

func _build_source_ball() -> void:
	if not is_instance_valid(p._knit_model): return
	if is_instance_valid(_source_model): _source_model.free()
	_source_model = p._knit_model.duplicate() as Node3D
	_ball.add_child(_source_model)
	_source_model.position = Vector3(0, -0.25, 0)  # centre the original wound ball on its visual pivot
	var anim := _source_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var clip: String = p._knit_names.get("curl", "")
		if clip != "":
			anim.play(clip)
			anim.seek(anim.current_animation_length, true)
			anim.advance(0)
	_ball.mesh = null

func reset(reset_input := true) -> void:
	_finish_reconstruction()
	state = State.WALK
	_ground_thread = false
	_cast_authorized = false
	_cast_path.clear()
	_trace_points.clear()
	if reset_input:
		_rt_previous = false
		_entry_armed = true
	_targets.clear()
	_path.clear()
	_guide = null
	_next_guide = null
	if p == null: return
	p.charging = false
	GameFeel.set_air_charge(p, false)
	p.pin_aiming = false
	p.pin_target_ok = false
	p._shape.shape = p._capsule
	p._visual.visible = true
	p._visual.scale = Vector3.ONE
	p._visual.rotation.x = 0
	p._visual.rotation.z = 0
	_ball.visible = false
	_needle.visible = false
	_strand.visible = false
	_preview.visible = false
	yarn_left = float(_cfg.get("length", 28))

func physics_step(f: InputFrame, delta: float) -> void:
	var rt_pressed := f.curl_held and not _rt_previous
	_rt_previous = f.curl_held
	if not f.curl_held: _entry_armed = true
	if f.color_pressed: p.cycle_yarn_color()
	if state == State.RAVEL:
		_ravel_clock += delta
		if _ravel_clock >= (float(_cfg.get("reconstruct_time", 0.2)) if reconstructing else float(_cfg.ravel_time)): reset(false)
		return
	if state in [State.SPEAR, State.EYE, State.GUIDES, State.UNRAVEL, State.PULL]:
		_elapsed += delta
		yarn_left -= float(_cfg.idle_drain) * delta
		if yarn_left <= 0:
			_return("Yarn exhausted")
			return
		if state == State.SPEAR: _spear_step(delta)
		elif state == State.PULL: _pull_step(delta)
		elif state == State.UNRAVEL: _unravel_step(f, delta)
		else: _thread_step(f, delta)
		return
	if state == State.AIM:
		_update_aim(f)
		p.velocity = p.velocity.lerp(Vector3.ZERO, 1 - exp(-12 * delta))
		p.velocity.y = -0.4
		p.move_and_slide()
		if p.is_on_floor():
			reset(false)
			return
		if not f.curl_held:
			p.charging = false
			GameFeel.set_air_charge(p, false)
			_begin(State.SPEAR)
			_build_source_ball()
			_cast_authorized = true
			_needle_position = _aim_origin
			_cast_path = [_needle_position]
			_cast_distance = 0
			_trace_distance = 0
			_projectile_velocity = _aim_direction * float(_cfg.spear_speed)
			p._combo("spear")
		return
	if f.curl_held and _entry_armed and p.is_on_floor() and p.velocity.y <= 0 and not f.jump_pressed:
		_begin(State.UNRAVEL)
		_ground_thread = true
		_build_source_ball()
		_thread_direction = p.facing
		p._combo("thread")
		return
	if rt_pressed and not p.is_on_floor():
		state = State.AIM
		_build_source_ball()
		p.pin_aiming = true
		p.charging = true
		p.charge_on_ground = false
		p.velocity.y = -0.4
		_aim_heading = Vector3(-p.camera_basis.z.x, 0, -p.camera_basis.z.z).normalized()
		_aim_pitch = 0
		GameFeel.set_air_charge(p, true)
		_update_aim(f)
		return
	var walk := InputFrame.new()
	walk.move = f.move * (0.45 if state == State.AIM else 1.0)
	walk.jump_pressed = f.jump_pressed
	walk.jump_held = f.jump_held
	walk.jump_released = f.jump_released
	p._physics_foot(walk, delta)

func cancel_for_blink() -> void:
	if state in [State.SPEAR, State.EYE, State.GUIDES, State.UNRAVEL, State.PULL]:
		# Never restore the bear inside a tiny opening.
		if not _capsule_clear(p.global_position):
			p.global_transform = _origin
			p.facing = _origin_facing
	reset(false)
	_entry_armed = false

func _unravel_step(f: InputFrame, delta: float) -> void:
	if not f.curl_held:
		_arrive(p.global_position)
		return
	var wish: Vector3 = p._wish_dir(f.move)
	if wish.length() > 0.1:
		var angle := _thread_direction.signed_angle_to(wish.normalized(), Vector3.UP)
		_thread_direction = _thread_direction.rotated(Vector3.UP, clampf(angle, -float(_cfg.thread_turn_rate) * delta, float(_cfg.thread_turn_rate) * delta))
	if f.move.y < -0.15:
		var before: Vector3 = p.global_position
		p.move_and_collide(_thread_direction * float(_cfg.get("ground_speed", 12)) * delta)
		_consume(before)
	if yarn_left <= 0: _return("Yarn exhausted")

func _begin(next: State) -> void:
	_origin = p.global_transform
	_origin_facing = p.facing
	state = next
	if next == State.UNRAVEL: GameFeel.set_air_charge(p, true)
	_entry_armed = false
	returned = false
	last_result = ""
	yarn_left = float(_cfg.length)
	_elapsed = 0
	_path = [p.global_position]
	p.pin_aiming = false
	p.pin_target_ok = false
	p.velocity = Vector3.ZERO
	p._shape.shape = _thread_shape
	p._visual.visible = next == State.SPEAR
	_preview.visible = false

func _update_aim(f: InputFrame) -> void:
	_aim_origin = p.global_position + Vector3.UP * 0.2
	if p.aim_camera_position != Vector3.INF:
		var distance: float = maxf(1, p.aim_camera_position.distance_to(_aim_origin))
		_aim_origin = p.aim_camera_position - p.camera_basis.z * distance
		var obstruction := _ray(p.global_position, _aim_origin)
		if not obstruction.is_empty(): _aim_origin = obstruction.position + obstruction.normal * 0.03
	var origin := _aim_origin
	var target: Vector3 = f.aim_at if f.aim_at != Vector3.INF else p.reticle_target
	if target == Vector3.INF: target = origin - p.camera_basis.z * 8
	var offset := target - origin
	var horizontal := Vector3(offset.x, 0, offset.z)
	var speed := float(_cfg.spear_speed)
	var gravity := float(_cfg.spear_gravity)
	var distance := horizontal.length()
	var discriminant := pow(speed, 4) - gravity * (gravity * distance * distance + 2 * offset.y * speed * speed)
	_aim_direction = offset.normalized()
	if discriminant >= 0 and distance > 0.001:
		var elevation := atan((speed * speed - sqrt(discriminant)) / (gravity * distance))
		_aim_direction = horizontal.normalized() * cos(elevation) + Vector3.UP * sin(elevation)
	_aim_pitch = asin(clampf(_aim_direction.y, -1, 1))
	_aim_bank = 0
	var pos := origin
	var vel := _aim_direction * float(_cfg.spear_speed)
	var arc: Array = [pos]
	p.pin_target_ok = false
	for i in 45:
		var next := pos + vel * 0.035
		var used := 0.0
		for j in range(1, arc.size()): used += arc[j - 1].distance_to(arc[j])
		if used + pos.distance_to(next) > float(_cfg.cast_length): break
		var hit := _ray(pos, next)
		if not hit.is_empty():
			arc.append(hit.position)
			p.pin_target_ok = _soft(hit.collider)
			p.pin_target = hit.position
			p.pin_target_normal = hit.normal
			break
		arc.append(next)
		pos = next
		vel.y -= float(_cfg.spear_gravity) * 0.035
	_preview.visible = false  # no preview yarn beyond the aimed needle
	p.facing = Vector3(_aim_direction.x, 0, _aim_direction.z).normalized()

func _spear_step(delta: float) -> void:
	# The needle flies independently. Knit stays a bear until an authorized soft hit.
	_projectile_velocity.y -= float(_cfg.spear_gravity) * delta
	var motion := _projectile_velocity * delta
	var remaining := float(_cfg.cast_length) - _cast_distance
	motion = motion.limit_length(maxf(0, remaining))
	var next: Vector3 = _needle_position + motion
	var hit := _ray(_needle_position, next)
	if not hit.is_empty(): next = hit.position
	_cast_distance += _needle_position.distance_to(next)
	_cast_path.append(next)
	p.move_and_collide(next - p.global_position)
	yarn_left = maxf(0.01, float(_cfg.length) * (1 - _cast_distance / float(_cfg.cast_length)))
	if not hit.is_empty():
		_needle_position = hit.position
		if _cast_authorized and _soft(hit.collider):
			var normal: Vector3 = hit.normal
			_attachment_point = hit.position
			_attachment_exit = hit.position + normal * (0.85 if absf(normal.y) > 0.7 else 0.46)
			if not _capsule_clear(_attachment_exit):
				_return("No room to ravel")
				return
			p._combo("thread")
			_arrive(_attachment_exit)
		else: _return("Needlecast requires an airborne cast")
	else:
		_needle_position = next
		if _cast_distance >= float(_cfg.cast_length) - 0.001: _return("Needlecast range exhausted")

func _pull_step(delta: float) -> void:
	# Yarn chases the recorded ballistic arc. Knit reforms only when it reaches the pin.
	var travel := minf(float(_cfg.trace_speed) * delta, _cast_distance - _trace_distance)
	_trace_distance += travel
	yarn_left -= travel
	_trace_points = [_path[0]]
	var remaining := _trace_distance
	for i in range(1, _path.size()):
		var a: Vector3 = _path[i - 1]
		var b: Vector3 = _path[i]
		var length := a.distance_to(b)
		if remaining >= length:
			_trace_points.append(b)
			remaining -= length
		else:
			_trace_points.append(a.lerp(b, remaining / maxf(length, 0.0001)))
			break
	if yarn_left <= 0: _return("Yarn exhausted")
	elif _trace_distance >= _cast_distance - 0.001:
		_arrive(_attachment_exit)

func _ground_ball(at: Vector3, size: float) -> void:
	var hit := _ray(at + Vector3.UP * 2, at + Vector3.DOWN * 128)
	if hit.is_empty():
		_ball.visible = false
		return
	# Radius follows the shrinking model so its bottom never lifts off the support.
	_ball.global_position = hit.position + Vector3.UP * (0.5 * size)

func _thread_step(f: InputFrame, delta: float) -> void:
	if _targets.is_empty():
		if state == State.EYE:
			_arrive(p.global_position)
			return
		if not is_instance_valid(_guide):
			_return("Guide lost")
			return
		if _guide.get_meta("thread_exit", false):
			_arrive(p.global_position)
			return
		if not f.curl_held:
			_return("Thread released before an exit")
			return
		_next_guide = _choose_guide(f.move)
		if _next_guide == null: return
		_targets.append(_next_guide.global_position)
	var goal: Vector3 = _targets[0]
	var offset: Vector3 = goal - p.global_position
	var before: Vector3 = p.global_position
	var collision = p.move_and_collide(offset.limit_length(float(_cfg.thread_speed) * delta))
	_consume(before)
	if collision != null:
		_return("Thread blocked")
		return
	if p.global_position.distance_to(goal) < 0.08:
		_targets.pop_front()
		if _next_guide != null:
			_guide = _next_guide
			_next_guide = null
	if yarn_left <= 0: _return("Yarn exhausted")

func _near_entry() -> Node3D:
	var best: Node3D
	var score := float(_cfg.entry_reach)
	for group in ["needle_eye", "yarn_guide"]:
		for node in get_tree().get_nodes_in_group(group):
			if not node is Node3D or float(node.get_meta("aperture_radius", 0.28)) > 0.5: continue
			if group == "yarn_guide" and absf(node.global_position.y - p.global_position.y) > float(_cfg.horizontal_tolerance): continue
			var d: float = node.global_position.distance_to(p.global_position)
			if d < score:
				best = node
				score = d
	return best

func _choose_guide(move: Vector2) -> Node3D:
	var direction: Vector3 = p._wish_dir(move)
	if direction.length() < 0.3: return null
	var candidates: Array = _guide.guide_neighbors() if _guide.has_method("guide_neighbors") else get_tree().get_nodes_in_group("yarn_guide")
	var best: Node3D
	var score := -INF
	for node in candidates:
		if node == _guide or not node is Node3D or not node.is_in_group("yarn_guide"): continue
		var offset: Vector3 = node.global_position - _guide.global_position
		if absf(offset.y) > float(_cfg.horizontal_tolerance) or offset.length() > float(_cfg.guide_range) or offset.length() < 0.2: continue
		if float(node.get_meta("aperture_radius", 0.28)) > 0.5: continue
		var dot := offset.normalized().dot(direction)
		if dot < 0.65 or not _ray(_guide.global_position, node.global_position).is_empty(): continue
		var rank := dot * 10 - offset.length() * 0.1
		if rank > score:
			score = rank
			best = node
	return best

func _consume(before: Vector3) -> void:
	yarn_left -= before.distance_to(p.global_position)
	if _path.back().distance_to(p.global_position) > 0.12: _path.append(p.global_position)

func _capsule_clear(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = p._capsule
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.collision_mask = 5
	query.exclude = [p.get_rid()]
	return p.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _arrive(at: Vector3) -> void:
	GameFeel.set_air_charge(p, false)
	if not _capsule_clear(at):
		_return("No room to ravel")
		return
	p.global_position = at
	p.velocity = Vector3.ZERO
	p._shape.shape = p._capsule
	if state == State.PULL:
		p._burst(at, p.yarn_col.lightened(0.3), 1.2)
		p._fx_ring(at, p.yarn_col, 1.8, 0.25)
		p._play(p._snd_chime, 1.4, -8)
	state = State.RAVEL
	_ravel_clock = 0
	if _cast_authorized: _begin_reconstruction()
	last_result = "arrived"
	p._say("Ravelled!", p.yarn_col)

func _return(reason: String) -> void:
	GameFeel.set_air_charge(p, false)
	if state == State.SPEAR:
		# A missed/refused cast never grants the yarn-ball traversal pose.
		p.global_transform = _origin
		p.facing = _origin_facing
		p.velocity = Vector3.ZERO
		reset(false)
		returned = true
		last_result = reason
		p._say(reason + " - back to the last position", p.yarn_col)
		return
	p.global_transform = _origin
	p.facing = _origin_facing
	p.velocity = Vector3.ZERO
	p._shape.shape = p._capsule
	state = State.RAVEL
	_ravel_clock = 0
	returned = true
	_path.reverse()
	last_result = reason
	p._say(reason + " - back to the last position", p.yarn_col)

func _begin_reconstruction() -> void:
	reconstructing = true
	p._visual.visible = true
	p._visual.scale = Vector3.ONE
	p._visual.rotation.x = 0
	p._visual.rotation.z = 0
	p._knit_play("idle", 0)
	p._knit_anim.seek(0, true)
	for node in p._knit_model.find_children("*", "MeshInstance3D", true, false):
		var model := node as MeshInstance3D
		if model.mesh == null: continue
		for surface in model.mesh.get_surface_count():
			var original := model.get_active_material(surface) as StandardMaterial3D
			if original == null: continue
			var mat := ShaderMaterial.new()
			mat.shader = ReconstructionShader
			mat.set_shader_parameter("yarn_colour", original.albedo_color)
			mat.set_shader_parameter("has_texture", original.albedo_texture != null)
			if original.albedo_texture != null: mat.set_shader_parameter("yarn_texture", original.albedo_texture)
			mat.set_shader_parameter("bottom", p.global_position.y - 0.86)
			mat.set_shader_parameter("height", 1.75)
			_rebuild_materials.append([model, surface, model.get_surface_override_material(surface), mat])
			model.set_surface_override_material(surface, mat)
	if _rebuild_threads.is_empty():
		for i in 8:
			var thread := Strand.new()
			add_child(thread)
			thread.top_level = true
			thread.global_transform = Transform3D.IDENTITY
			_rebuild_threads.append(thread)
	_update_reconstruction()

func _finish_reconstruction() -> void:
	for entry in _rebuild_materials:
		if is_instance_valid(entry[0]): entry[0].set_surface_override_material(entry[1], entry[2])
	_rebuild_materials.clear()
	for thread in _rebuild_threads: thread.visible = false
	reconstructing = false

func _update_reconstruction() -> void:
	var t := clampf(_ravel_clock / float(_cfg.get("reconstruct_time", 0.2)), 0, 1)
	_ball.visible = false
	_strand.visible = false
	p._visual.visible = true
	p._visual.scale = Vector3.ONE
	for entry in _rebuild_materials: entry[3].set_shader_parameter("progress", clampf((t - 0.1) / 0.8, 0, 1))
	var centres := [Vector3(-0.18,-0.66,0.06), Vector3(0.18,-0.66,0.06), Vector3(0,-0.31,0), Vector3(-0.4,-0.3,0), Vector3(0.4,-0.3,0), Vector3(0,0.2,0), Vector3(-0.36,0.47,0), Vector3(0.36,0.47,0)]
	var sizes := [Vector3(0.19,0.14,0.17), Vector3(0.19,0.14,0.17), Vector3(0.38,0.25,0.32), Vector3(0.13,0.18,0.13), Vector3(0.13,0.18,0.13), Vector3(0.50,0.37,0.46), Vector3(0.14,0.16,0.08), Vector3(0.14,0.16,0.08)]
	for i in centres.size():
		var start: float = [0.0,0.0,0.06,0.15,0.15,0.26,0.45,0.45][i]
		var local := clampf((t - float(start)) / 0.45, 0, 1)
		var points: Array = []
		if local > 0 and t < 0.94:
			for j in maxi(2, int(local * 90)):
				var v := float(j) / 90.0
				var angle := v * TAU * 7 + t * TAU * 2
				var radius := sqrt(maxf(0, 1 - pow(2*v-1, 2)))
				var point: Vector3 = centres[i] + sizes[i] * Vector3(cos(angle)*radius, 2*v-1, sin(angle)*radius)
				points.append(p._visual.global_transform * point)
		_rebuild_threads[i].draw_path(points, p.yarn_col.lightened(0.12), 0.018 * (1 - t * 0.4))

func _soft(node) -> bool:
	# Temporary playtest rule: every physical surface accepts Needlecast.
	return node is Node

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 5, [p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(query)

func update_visual(delta: float) -> void:
	var travelling := state in [ State.EYE, State.GUIDES, State.UNRAVEL, State.PULL]
	_ball.visible = travelling or state == State.RAVEL
	_needle.visible = state in [State.AIM, State.SPEAR, State.UNRAVEL, State.PULL]
	if is_instance_valid(p._tool_holder): p._tool_holder.visible = false
	if travelling:
		p._visual.visible = false
		_ball.rotate_y(delta * 2.2)
		_ball.rotate_x(delta * 0.8)
		var fraction := clampf(yarn_left / float(_cfg.length), 0.05, 1)
		if state == State.PULL: fraction = clampf(1 - _trace_distance / maxf(_cast_distance, 0.001), 0.05, 1)
		var size := lerpf(0.12, 0.9, fraction)
		if state != State.SPEAR and is_instance_valid(_guide):
			size = minf(size, float(_guide.get_meta("aperture_radius", 0.28)) * 1.6)
		_ball.scale = Vector3.ONE * (lerpf(0.08, 1.35, fraction) if _ground_thread else size)
		_ground_ball(_origin.origin if _ground_thread else p.global_position, _ball.scale.x)
		var points := _path.duplicate()
		if state == State.PULL:
			points = [_ball.global_position]
			points.append_array(_trace_points)
		else: points.append(p.global_position + _thread_direction * 0.5 if _ground_thread else p.global_position)
		_strand.draw_path(points, p.yarn_col, 0.025)
	elif state == State.RAVEL:
		if reconstructing:
			_update_reconstruction()
		else:
			var t := clampf(_ravel_clock / float(_cfg.ravel_time), 0, 1)
			p._visual.visible = true
			p._visual.scale = Vector3.ONE * maxf(0.02, t)
			_ball.scale = Vector3.ONE * (1 - t)
			if _cast_authorized: _ball.global_position = _needle_position
			else: _ground_ball(p.global_position, 1 - t)
			if _path.size() > 1:
				var remaining := _path.slice(mini(int(t * (_path.size() - 1)), _path.size() - 1))
				remaining.append(p.global_position)
				_strand.draw_path(remaining, p.yarn_col, 0.025 * (1 - t))
	else:
		p._visual.visible = true
		p._visual.scale = Vector3.ONE
		_strand.visible = false
		if state == State.SPEAR:
			_strand.visible = false
	if state == State.UNRAVEL:
		_ball.visible = true
		p._visual.visible = false
	if state == State.SPEAR:
		p._visual.visible = false
		_ball.visible = true
		var fraction := clampf(1 - _cast_distance / float(_cfg.cast_length), 0.08, 1)
		_ball.scale = Vector3.ONE * fraction
		_ball.global_position = _needle_position - _projectile_velocity.normalized() * (0.55 + 2.05 * float(_cfg.needle_scale))
		_ball.global_position.y = _needle_position.y
		_ball.rotate_x(delta * 2.2)
		_ball.rotate_y(delta * 0.8)
	if state == State.AIM:
		# The needle tip itself sits on the reticle ray; yarn ends at its eye.
		p._visual.visible = false
		_needle.visible = true
		var scale := float(_cfg.needle_scale)
		_needle.global_position = _aim_origin - _aim_direction * (1.15 * scale)
		_needle.global_basis = p._basis_from_up(_aim_direction).scaled(Vector3.ONE * scale)
		var eye := _needle.global_position - _aim_direction * (0.9 * scale)
		_ball.visible = true
		_ball.scale = Vector3.ONE
		_ball.global_position = eye - _aim_direction * 0.55 - p.camera_basis.x * 0.65
		_ball.global_position.y = eye.y
		_ball.rotate_x(delta * 2.2)
		_strand.draw_path([_ball.global_position, eye], p.yarn_col, 0.025)
	elif state == State.UNRAVEL:
		_needle.global_position = p.global_position + _thread_direction * (0.5 + 0.9 * float(_cfg.needle_scale))
		_needle.global_basis = p._basis_from_up(_thread_direction).scaled(Vector3.ONE * float(_cfg.needle_scale))
	elif state == State.PULL:
		_needle.global_position = _attachment_point - _projectile_velocity.normalized() * (0.7 * float(_cfg.needle_scale))
		_needle.global_basis = p._basis_from_up(_projectile_velocity.normalized()).scaled(Vector3.ONE * float(_cfg.needle_scale))
	elif state == State.SPEAR:
		_needle.global_position = _needle_position - _projectile_velocity.normalized() * (1.15 * float(_cfg.needle_scale))
		_needle.global_basis = p._basis_from_up(_projectile_velocity.normalized()).scaled(Vector3.ONE * float(_cfg.needle_scale))
		var eye := _needle.global_position - _projectile_velocity.normalized() * (0.9 * float(_cfg.needle_scale))
		_strand.draw_path([_ball.global_position, eye], p.yarn_col, 0.025)
