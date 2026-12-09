extends Node3D
## Cord cast -> pendulum -> fling, with one reel boost and a finite sleeper per airtime.
const Strand = preload("res://scripts/player/characters/traversal_strand.gd")
var p
var _cfg: Dictionary
var hook: Node3D
var casting := false
var hooked := false
var sleeping := false
var reel_ready := true
var has_flung := false
var sleep_left := 1.0
var wobble_angle := 0.0
var _wobble_goal := 0.0
var _wobble_clock := 0.0
var _rng := RandomNumberGenerator.new()
var _head := Vector3.ZERO
var _last_hook := Vector3.ZERO
var _sleep_velocity := Vector3.ZERO
var _sleep_armed := true
var _line: MeshInstance3D
var _retract := 0.0
var _rt_previous := false
var _ground_roll := false
var _hover_phase := 0.0
var _face_phase := 0.0
var hover_pose := false
var _last_hook_node: Node3D
var _hoop: MeshInstance3D
var _spin_marks: Node3D
var bashing := false
var bash_cooldown := 0.0
var _bash_t := 0.0
var _bash_direction := Vector3.FORWARD
var _bash_air_ready := true
var _bash_hits: Dictionary = {}
var _bash_origin := Vector3.ZERO
var _bash_anchor := Vector3.ZERO
var _bash_entry_velocity := Vector3.ZERO
var _bash_returning := false
var _bash_return_t := 0.0
var _bash_roll_phase := 0.0
var _bash_from_ground := false

func setup(owner_player) -> void:
	p = owner_player
	_cfg = Rules.physics.characters.yeoyo
	_rng.seed = 74731  # repeatable wobble for tests/replays; varied throughout a run
	_line = Strand.new()
	add_child(_line)
	_line.top_level = true
	_line.global_transform = Transform3D.IDENTITY
	_hoop = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.19
	ring.outer_radius = 0.26
	_hoop.mesh = ring
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("c9dce3")
	metal.metallic = 0.8
	_hoop.material_override = metal
	add_child(_hoop)
	reset()

func reset() -> void:
	bashing = false
	bash_cooldown = 0
	_bash_air_ready = true
	_bash_hits.clear()
	casting = false
	hooked = false
	sleeping = false
	hover_pose = false
	hook = null
	reel_ready = true
	has_flung = false
	sleep_left = float(_cfg.get("sleep_time", 1))
	_sleep_armed = true
	_retract = 0
	_rt_previous = false
	_ground_roll = false
	if p != null: p.latched = false
	_last_hook_node = null
	if _hoop != null: _hoop.visible = false
	if _line != null: _line.visible = false

func physics_step(f: InputFrame, delta: float, raw_rt: Variant = null) -> bool:
	var rt: bool = f.curl_held if raw_rt == null else bool(raw_rt)
	var hook_pressed := rt and not _rt_previous
	_rt_previous = rt
	bash_cooldown = maxf(0, bash_cooldown - delta)
	var grounded: bool = p.is_on_floor() and p.velocity.y <= 0
	if grounded and not bashing:
		var support: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position,p.global_position+Vector3.DOWN*(p._half_height()+0.12),5,[p.get_rid()]))
		if not support.is_empty() and support.normal.y > 0.7: _bash_air_ready = true
	if f.checker_pressed and not bashing and bash_cooldown <= 0 and (grounded or _bash_air_ready): _begin_bash(f)
	if bashing:
		_bash_step(delta)
		return true
	if grounded: hover_pose = false
	if grounded and hook_pressed and not hooked and not casting:
		var floor_hook := _find_hook()
		if floor_hook != null:
			hook = floor_hook
			casting = true
			_head = p.global_position
			_ground_roll = false
	if not rt: _ground_roll = false
	if grounded and rt and not hooked and not casting: _ground_roll = true
	# A ground-started hold remains a roll through a jump; re-press in air to hook.
	f.curl_held = p.curl_toggled or _ground_roll
	if p.is_on_floor() and p.velocity.y <= 0 and not hooked:
		reel_ready = true
		has_flung = false
	sleeping = false
	if hooked:
		if f.jump_pressed:
			_detach(true)
			p.velocity.y = maxf(p.velocity.y + float(_cfg.swing_jump_bonus), float(_cfg.swing_jump_up))
			p.jump_cut_done = true
			p._say("Swing jump! RT catches the next hook", Color("67d5df"))
			p.move_and_collide(p.velocity * delta)
			return true
		if not is_instance_valid(hook):
			_detach(false)
		elif hook_pressed:
			var next_hook := _find_hook()
			if next_hook != null:
				_detach(true)
				hook = next_hook
				casting = true
				_head = p.global_position
				hook_pressed = false
			else:
				_swing(f, delta)
				return true
		else:
			_swing(f, delta)
			return true
	elif casting:
		if not is_instance_valid(hook):
			casting = false
		else:
			_head = _head.move_toward(hook.global_position, float(_cfg.cord_speed) * delta)
			if not _clear(p.global_position, _head): casting = false
			elif _head.distance_to(hook.global_position) < 0.1:
				casting = false
				hooked = true
				_bash_air_ready = true
				hover_pose = false
				# Lift a grounded catch with collision checks, then set rope length.
				var floor_hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position, p.global_position + Vector3.DOWN * (p._half_height() + 0.3), 5, [p.get_rid()]))
				if not floor_hit.is_empty() and floor_hit.normal.y > 0.7:
					p.move_and_collide(Vector3.UP * float(_cfg.get("hook_floor_lift", 0.8)))
				p.latched = true
				p.latch_mode = "pendulum"
				p.pin_pos = hook.global_position
				p.rope_len = clampf(p.global_position.distance_to(p.pin_pos), 1.8, float(_cfg.hook_range))
				# Assisted catch bends existing momentum into the new swing arc.
				var radial: Vector3 = (p.global_position - p.pin_pos).normalized()
				var tangent: Vector3 = p.velocity - radial * p.velocity.dot(radial)
				if tangent.length() > 0.5:
					p.velocity = tangent.normalized() * minf(p.velocity.length(), float(_cfg.swing_max_speed))
				reel_ready = true
				p._combo("hook")
				p._say("Hooked! Steer to build momentum. A jumps off; RT catches the next hook", Color("67d5df"))
	if hook_pressed and not grounded and not _ground_roll and not casting and not hooked:
		hook = _find_hook()
		if hook != null:
			casting = true
			_head = p.global_position
	f.y_pressed = false
	f.checker_pressed = false
	# A hover preserves horizontal momentum and keeps falling; it cannot add lift.
	if not p.is_on_floor() and f.jump_held and not f.jump_pressed and p.velocity.y <= 0 and not hooked:
		sleeping = true
		hover_pose = true
		p.velocity.y = maxf(p.velocity.y - Rules.gravity_down * float(_cfg.hover_gravity_scale) * delta, -float(_cfg.hover_max_fall))
		p._steer(p._wish_dir(f.move), delta, float(_cfg.air_control) * 0.6)
		p.move_and_slide()
		return true
	return false

func cancel_for_blink() -> void:
	if bashing: _end_bash()
	if hooked: _detach(false)
	casting = false
	sleeping = false

func _begin_bash(f: InputFrame) -> void:
	_bash_entry_velocity = p.velocity
	_bash_returning = false
	_bash_return_t = 0
	casting = false
	sleeping = false
	hover_pose = false
	bashing = true
	_bash_t = 0
	_bash_air_ready = false
	_bash_hits.clear()
	bash_cooldown = float(_cfg.bash.cooldown)
	var wish: Vector3 = p._wish_dir(f.move)
	_bash_direction = wish.normalized() if wish.length() > 0.2 else Vector3(p.facing.x,0,p.facing.z).normalized()
	if _bash_direction.length() < 0.1: _bash_direction = Vector3.FORWARD
	p._set_form(1)
	_bash_origin = p.global_position
	_bash_roll_phase = p._yo_spin
	var floor_start: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position,p.global_position+Vector3.DOWN*0.65,5,[p.get_rid()]))
	_bash_from_ground = not hooked and not floor_start.is_empty() and floor_start.normal.y > 0.7
	_bash_anchor = hook.global_position if hooked and is_instance_valid(hook) else _bash_origin
	p.velocity = _bash_direction * float(_cfg.bash.speed) + Vector3.UP * float(_cfg.bash.up_speed)
	p.facing = _bash_direction
	p.jump_cut_done = true
	p._combo("bash")
	p._burst(p.global_position - _bash_direction * 0.3, Color("67d5df"), 0.55)

func _end_bash() -> void:
	bashing = false
	p.velocity = _bash_entry_velocity
	bash_cooldown = float(_cfg.bash.cooldown)
	if not p.curl_toggled and not _ground_roll: p._set_form(0)

func _try_bash(target: Object) -> bool:
	if not target is Node3D or not target.has_method("take_bash"): return false
	if _bash_hits.has(target.get_instance_id()): return false
	var obstruction: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position, target.global_position, 31, [p.get_rid()]))
	if not obstruction.is_empty() and obstruction.collider != target: return false
	_bash_hits[target.get_instance_id()] = true
	target.take_bash(_bash_direction * float(_cfg.bash.knockback) + Vector3.UP * 2, int(_cfg.bash.damage))
	p._burst(p.global_position + _bash_direction * 0.4, Color("fff0c8"), 1.0)
	GameFeel.request_hit_stop(0.045)
	p._say("BASH!", Color("67d5df"))
	return true

func _bash_step(delta: float) -> void:
	if _bash_returning:
		_bash_return_t += delta
		var offset: Vector3 = _bash_origin - p.global_position
		var motion := offset.limit_length(float(_cfg.bash.return_speed) * delta)
		if _bash_from_ground:
			var floor_hit: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP*0.1,p.global_position+Vector3.DOWN*1.0,5,[p.get_rid()]))
			if not floor_hit.is_empty() and floor_hit.normal.y > 0.7:
				var flat := Vector3(offset.x,0,offset.z).limit_length(float(_cfg.bash.return_speed)*delta)
				motion = flat + Vector3.UP * clampf(floor_hit.position.y + 0.501 - p.global_position.y,-float(_cfg.bash.return_speed)*delta,float(_cfg.bash.return_speed)*delta)
		p.velocity = motion / maxf(delta, 0.0001)
		var blocked = p.move_and_collide(motion)
		if blocked != null and blocked.get_normal().y > 0.7:
			p.move_and_collide(motion.slide(blocked.get_normal()))
		if p.global_position.distance_to(_bash_origin) < 0.025 or (blocked != null and absf(blocked.get_normal().y) < 0.7) or _bash_return_t > 0.6:
			_end_bash()
		return
	_bash_t += delta
	p.velocity.y -= float(_cfg.bash.gravity) * delta
	var motion: Vector3 = p.velocity * delta
	var remaining := maxf(0, float(_cfg.bash.reach) - p.global_position.distance_to(_bash_origin))
	motion = motion.limit_length(remaining)
	var collision = p.move_and_collide(motion)
	var hit := false
	if collision != null:
		hit = _try_bash(collision.get_collider())
		if not hit: p.velocity = p.velocity.slide(collision.get_normal())
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.58
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY,p.global_position + _bash_direction * 0.2)
	query.collision_mask = 31
	query.exclude = [p.get_rid()]
	query.collide_with_areas = true
	for contact in p.get_world_3d().direct_space_state.intersect_shape(query, 8):
		hit = _try_bash(contact.collider) or hit
	if hit or _bash_t >= float(_cfg.bash.duration) or p.global_position.distance_to(_bash_origin) >= float(_cfg.bash.reach) or (collision != null and absf(collision.get_normal().y) < 0.7):
		_bash_returning = true

func _find_hook() -> Node3D:
	var best: Node3D
	var score := INF
	var forward: Vector3 = -p.camera_basis.z
	var nodes: Array = get_tree().get_nodes_in_group("yoyo_hook")
	# Existing hanging pins remain usable hooks; ground orbit pins are not hooks.
	for node in get_tree().get_nodes_in_group("pivot_pin"):
		if node.get_meta("overhead", false): nodes.append(node)
	for node in nodes:
		if not node is Node3D or node == hook or node == _last_hook_node: continue
		var offset: Vector3 = node.global_position - p.global_position
		var d := offset.length()
		if d > float(_cfg.hook_range) or d < 1 or forward.dot(offset.normalized()) < -0.1: continue
		if not _clear(p.global_position, node.global_position): continue
		var rank := d - 4 * forward.dot(offset.normalized())
		if rank < score:
			best = node
			score = rank
	return best

func _clear(a: Vector3, b: Vector3) -> bool:
	return p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 5, [p.get_rid()])).is_empty()

func _swing(f: InputFrame, delta: float) -> void:
	p.pin_pos = hook.global_position
	if not _clear(p.global_position, p.pin_pos):
		_detach(false)
		return
	# Small constrained steps reduce rope stretch and remove radial, not tangential, speed.
	for step in 3:
		var dt := delta / 3.0
		var offset: Vector3 = p.global_position - p.pin_pos
		var radial := offset.normalized()
		var pump: Vector3 = p._wish_dir(f.move)
		pump -= radial * pump.dot(radial)
		p.velocity += (Vector3.DOWN * Rules.gravity_up + pump * float(_cfg.pump_accel)) * dt
		p.velocity *= exp(-float(_cfg.swing_damping) * dt)
		p.velocity = p.velocity.limit_length(float(_cfg.swing_max_speed))
		var collision = p.move_and_collide(p.velocity * dt)
		if collision != null: p.velocity = p.velocity.slide(collision.get_normal())
		offset = p.global_position - p.pin_pos
		if offset.length() > p.rope_len:
			radial = offset.normalized()
			p.move_and_collide(-radial * (offset.length() - p.rope_len))
			var outward: float = p.velocity.dot(radial)
			if outward > 0: p.velocity -= radial * outward
	var flat := Vector3(p.velocity.x, 0, p.velocity.z)
	if flat.length() > 0.5: p.facing = flat.normalized()

func _detach(fling: bool) -> void:
	hooked = false
	casting = false
	p.latched = false
	if is_instance_valid(hook):
		_last_hook = hook.global_position
		_last_hook_node = hook
	if fling:
		p._refill_air()
		if not p.curl_toggled: p._set_form(0)  # skip the legacy uncurl pop on release
		p._combo("swing")
		p._say("Fling! RT catches the next hook", Color("67d5df"))
		has_flung = true
		sleep_left = float(_cfg.sleep_time)
		_sleep_armed = true
	_retract = 0.35
	hook = null

func _reel() -> void:
	if not reel_ready or not has_flung: return
	var to_hook: Vector3 = _last_hook - p.global_position
	if to_hook.length() > float(_cfg.hook_range) or not _clear(p.global_position, _last_hook): return
	reel_ready = false
	sleeping = false
	_sleep_armed = false
	# A single tug along the actual cord direction, rather than a guaranteed vertical launch.
	p.velocity += to_hook.normalized() * float(_cfg.reel_impulse)
	p._combo("reel")
	p._say("Reel boost!", Color("67d5df"))
	p._burst(p.global_position, Color("67d5df"), 1.4)
	_retract = 0.35

func _ensure_spin_marks() -> void:
	if is_instance_valid(_spin_marks) and _spin_marks.get_parent() == p._yo_wheel: return
	if is_instance_valid(_spin_marks): _spin_marks.queue_free()
	_spin_marks = Node3D.new()
	p._yo_wheel.add_child(_spin_marks)
	var cream = p._unshaded(Color("fff3cf"))
	var teal = p._unshaded(Color("145863"))
	# Unequal spokes and partial rim streaks break the circular symmetry.
	for side in [-1.0, 1.0]:
		for spoke in 3:
			var angle := float(spoke) * TAU / 3
			var a := Vector3(side * 0.325, cos(angle) * 0.14, sin(angle) * 0.14)
			var b := Vector3(side * 0.325, cos(angle) * 0.35, sin(angle) * 0.35)
			p._yo_thread(_spin_marks, cream if spoke == 0 else teal, a, b, 0.022 if spoke == 0 else 0.014)
			for j in 9:
				var u := angle + float(j) * 0.065
				var v := u + 0.065
				p._yo_thread(_spin_marks, cream, Vector3(side * 0.22, cos(u) * 0.43, sin(u) * 0.43), Vector3(side * 0.22, cos(v) * 0.43, sin(v) * 0.43), 0.007 + float(j) * 0.001)
	# Broad cross-rim ticks stay visible from the low gameplay camera angle.
	for i in 3:
		var angle := float(i) * TAU / 3
		var a := Vector3(-0.20, cos(angle) * 0.465, sin(angle) * 0.465)
		var b := Vector3(0.20, cos(angle) * 0.465, sin(angle) * 0.465)
		p._yo_thread(_spin_marks, cream if i == 0 else teal, a, b, 0.025)

func update_visual(delta: float) -> void:
	_ensure_spin_marks()
	_spin_marks.visible = sleeping or hover_pose
	if is_instance_valid(p._tool_holder): p._tool_holder.visible = false
	if bashing:
		_line.draw_path([_bash_anchor, _bash_anchor.lerp(p.global_position,0.5) + Vector3.DOWN * 0.04, p.global_position], Color("fff0c8"), 0.045)
	elif hooked and is_instance_valid(hook):
		_line.draw_path([p.global_position, p.global_position.lerp(hook.global_position, 0.5) + Vector3.DOWN * 0.08, hook.global_position], Color("fff0c8"), 0.045)
	elif casting:
		_line.draw_path([p.global_position, _head], Color("fff0c8"), 0.035)
	elif _retract > 0:
		_retract = maxf(0, _retract - delta)
		_line.draw_path([p.global_position, p.global_position.lerp(_last_hook, _retract / 0.35)], Color("fff0c8"), 0.025)
	else: _line.visible = false
	_hoop.visible = bashing or ((hooked or casting) and is_instance_valid(hook))
	if _hoop.visible:
		_hoop.global_position = _bash_anchor if bashing else (hook.global_position if hooked else _head)
		_hoop.rotation.x = PI * 0.5
	if sleeping or hover_pose:
		_hover_phase = wrapf(_hover_phase + delta * float(_cfg.hover_spin_speed) * (1.0 if sleeping else 0.45), -PI, PI)
		# Lay the disc planes flat. Rotate only about their true local-X axle.
		p._body.basis = Basis(Vector3.FORWARD, PI * 0.5)
		p._yo_wheel.basis = Basis(Vector3.RIGHT, _hover_phase)
		p._limbs_root.visible = true
		p._limbs_root.scale = Vector3.ONE
		p._limbs_root.global_basis = p._visual.global_basis
		_face_phase = wrapf(_face_phase + delta * float(_cfg.hover_face_speed), -PI, PI)
		p._yo_face.global_position = p._body.global_position
		p._yo_face.global_basis = p._visual.global_basis * Basis(Vector3.UP, _face_phase)
		p._spin.basis = Basis.IDENTITY
	elif p.form == 1:
		var speed: float = Vector2(p.velocity.x, p.velocity.z).length()
		p._body.rotation.z = sin(p._fx_t * 9) * (0.06 + 0.22 * (1 - clampf(speed / 6, 0, 1))) * clampf(speed, 0, 1)

	if hooked or casting or bashing: p._limbs_root.visible = false
	if bashing:
		var speed: float = Vector2(p.velocity.x,p.velocity.z).length()
		_bash_roll_phase += delta * speed / 0.5 * (-1.0 if _bash_returning else 1.0)
		p._visual.rotation.y = atan2(_bash_direction.x,_bash_direction.z)
		p._spin.basis = Basis.IDENTITY
		p._body.rotation = Vector3.ZERO
		p._yo_spin = _bash_roll_phase
		p._yo_wheel.rotation.x = _bash_roll_phase
