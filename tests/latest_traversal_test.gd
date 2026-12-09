extends Node3D
var failed := 0
func check(value: bool, label: String) -> void:
	print("CHECK ", "OK" if value else "FAIL", ": ", label)
	if not value: failed += 1
func _ready() -> void: run.call_deferred()
func run() -> void:
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor.add_child(shape)
	add_child(floor)
	floor.position.y = -0.5
	var p := Player.new()
	add_child(p)
	p.set_physics_process(false)
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), 0)
	var f := InputFrame.new()
	f.curl_held = true
	f.aim_at = Vector3(0, 2, -6)
	p.knit_moves.physics_step(f, 1.0/120)
	p.knit_moves.physics_step(InputFrame.new(), 1.0/120)
	GameFeel.clear_player(p)
	var start := p.position
	for i in 10: p.knit_moves.physics_step(InputFrame.new(), 1.0/120)
	p.knit_moves.update_visual(1.0/120)
	check(p.position.distance_to(start) > 1 and p.knit_moves._ball.visible and not p._visual.visible and p.knit_moves._ball.scale.x < 1, "airborne Knit is the shrinking original yarn ball travelling with the needle")
	check(absf(p.knit_moves._ball.global_position.y - p.knit_moves._needle_position.y) < 0.001, "flight yarn ball stays at the needle height")
	check(p.knit_moves._needle.scale.x < 0.4 and Rules.physics.characters.knit.yarn.cast_length == 8, "smaller needle and shorter eight-metre range")
	p.reticle_target = p.position + Vector3(0, -0.5, -5)
	p.knit_moves._update_aim(InputFrame.new())
	var origin: Vector3 = p.position + Vector3.UP * 0.2
	var direction: Vector3 = p.knit_moves._aim_direction
	var speed := float(Rules.physics.characters.knit.yarn.spear_speed)
	var time := 5 / (-direction.z * speed)
	var predicted := origin + direction * speed * time - Vector3.UP * 0.5 * float(Rules.physics.characters.knit.yarn.spear_gravity) * time * time
	check(predicted.distance_to(p.reticle_target) < 0.01, "ballistic Needlecast aims at the camera reticle point")
	p.knit_moves.state = p.knit_moves.State.AIM
	p.aim_camera_position = Vector3(0, 4, 3)
	p.camera_basis = Basis.IDENTITY
	p.knit_moves._update_aim(InputFrame.new())
	p.knit_moves.update_visual(1.0/120)
	var tip: Vector3 = p.knit_moves._needle.global_position + p.knit_moves._needle.global_basis.y * 1.15
	check(Vector2(tip.x, tip.y).distance_to(Vector2(p.aim_camera_position.x, p.aim_camera_position.y)) < 0.01, "the actual needle tip is centred on the reticle ray")
	check((p.knit_moves._needle.global_position - p.knit_moves._ball.global_position).dot(p.knit_moves._aim_direction) > 0.3, "the needle leads the yarn ball rather than sitting behind the yarn")
	check(not p.knit_moves._preview.visible, "aim yarn ends at the needle without a trajectory strand beyond it")
	check(p.knit_moves._needle.visible and p.knit_moves._needle.global_position.z < p.aim_camera_position.z, "needle remains visible in front of the aiming camera")
	for material in ["glass", "metal", "wood", "felt"]:
		var surface := StaticBody3D.new()
		surface.add_to_group(material)
		check(p.knit_moves._soft(surface), "Needlecast temporarily accepts " + material)
		surface.free()
	p.knit_moves._arrive(Vector3(0, 3, -5))
	check(p.knit_moves.state == p.knit_moves.State.RAVEL and p.knit_moves.reconstructing and Rules.physics.characters.knit.yarn.reconstruct_time <= 0.2, "arrival starts a fast yarn reconstruction instead of growing the whole bear")
	p.knit_moves._ravel_clock = 0.08
	p.knit_moves.update_visual(0)
	var coils_visible := false
	for thread in p.knit_moves._rebuild_threads: coils_visible = coils_visible or thread.visible
	check(coils_visible and p.knit_moves._rebuild_materials.size() > 0 and p._visual.scale == Vector3.ONE, "loose yarn coils assemble a full-size bear without scale-up")
	p.knit_moves.physics_step(InputFrame.new(),0.13)
	check(not p.knit_moves.reconstructing and p.knit_moves._rebuild_materials.is_empty(), "fast reconstruction restores ordinary materials and walking state")
	p.set_character("taw")
	p._charge_begin(true)
	f = InputFrame.new()
	f.curl_held = true
	f.move = Vector2.RIGHT
	var heading := p._charge_heading
	p._charge_update(f, 1.0/120, true)
	check(p._charge_heading.angle_to(heading) < 0.02, "Taw ground aim cannot snap sideways")
	p.set_character("yeoyo")
	p.position = Vector3(0, 5, 0)
	p.velocity = Vector3.ZERO
	p.move_and_slide()
	var first := TraversalAnchor.new()
	first.kind = TraversalAnchor.Kind.YOYO_HOOK
	add_child(first)
	first.position = Vector3(0, 9, -3)
	var second := TraversalAnchor.new()
	second.kind = TraversalAnchor.Kind.YOYO_HOOK
	add_child(second)
	second.position = Vector3(4, 9, -13)
	p.yeoyo_moves.hook = first
	p.yeoyo_moves.hooked = true
	p.rope_len = 5
	p.yeoyo_moves.physics_step(InputFrame.new(), 1.0/120, false)
	check(p.yeoyo_moves.hooked, "releasing RT keeps the current hook attached")
	p.yeoyo_moves.physics_step(InputFrame.new(), 1.0/120, true)
	check(p.yeoyo_moves.casting and p.yeoyo_moves.hook == second, "fresh RT transfers towards the second hook instead of reeling the old one")
	for i in 80:
		p.yeoyo_moves.physics_step(InputFrame.new(), 1.0/120, false)
		GameFeel.clear_player(p)
	check(p.yeoyo_moves.hooked and p.yeoyo_moves.hook == second, "second hook connects even after RT is released")
	p._update_visuals(1.0/120)
	p.yeoyo_moves.update_visual(1.0/120)
	check(not p._limbs_root.visible, "swinging hides arms and legs")
	p.velocity = Vector3(8, -3, -12)
	f = InputFrame.new()
	f.jump_pressed = true
	f.jump_held = true
	p.yeoyo_moves.physics_step(f, 1.0/120, false)
	GameFeel.clear_player(p)
	check(not p.yeoyo_moves.hooked and not p.latched and p.velocity.y >= 11 and absf(p.velocity.x-8)<0.01 and absf(p.velocity.z+12)<0.01, "A releases the swing upwards while preserving horizontal momentum")
	p.yeoyo_moves.reset()
	p.velocity = Vector3(1,-8,0)
	f = InputFrame.new()
	f.jump_held = true
	p.yeoyo_moves.physics_step(f, 1.0/120, false)
	p._update_visuals(1.0/120)
	p.yeoyo_moves.update_visual(1.0/120)
	check(p.velocity.y >= -3.01 and absf(p._yo_wheel.global_basis.x.normalized().dot(Vector3.UP)) > 0.99 and absf(p._body.global_basis.x.normalized().dot(p._yo_wheel.global_basis.x.normalized())) > 0.99, "hover discs lie flat and spin exactly around the axle through their centres")
	check(p.yeoyo_moves._spin_marks.visible and p.yeoyo_moves._spin_marks.get_child_count() > 10, "asymmetric spokes and rim streaks make hover spin readable")
	f.jump_held = false
	p.yeoyo_moves.physics_step(f,1.0/120,false)
	p._update_visuals(1.0/120)
	p.yeoyo_moves.update_visual(1.0/120)
	check(not p.yeoyo_moves.sleeping and p.yeoyo_moves.hover_pose and absf(p._yo_wheel.global_basis.x.normalized().dot(Vector3.UP)) > 0.99, "releasing hover drops normally but preserves the horizontal pose")
	var axle := p._yo_wheel.global_basis.x.normalized()
	var rim := p._yo_wheel.global_basis.y.normalized()
	for i in 5: p.yeoyo_moves.update_visual(1.0/120)
	check(p._yo_wheel.global_basis.x.normalized().dot(axle) > 0.999 and p._yo_wheel.global_basis.y.normalized().distance_to(rim) > 0.2, "spinning moves the rim while its central axle stays fixed")
	var expression_before := p._yo_face.global_basis
	for i in 30: p.yeoyo_moves.update_visual(1.0/120)
	check(expression_before.z.angle_to(p._yo_face.global_basis.z) > 1.5, "the hover expression turns much faster while the marked shell spins rapidly")
	p.set_character("knit")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0,0.85,0)),0)
	for i in 35: p._physics_foot(InputFrame.new(), 1.0/120)
	f = InputFrame.new()
	f.curl_held = true
	p.knit_moves.physics_step(f, 1.0/120)
	p.knit_moves.update_visual(1.0/120)
	GameFeel.clear_player(p)
	var source: Vector3 = p.knit_moves._ball.global_position
	var size: float = p.knit_moves._ball.scale.x
	var turning: Basis = p.knit_moves._ball.basis
	f.move = Vector2(0,-1)
	for i in 50:
		p.knit_moves.physics_step(f, 1.0/120)
		p.knit_moves.update_visual(1.0/120)
	check(p.knit_moves._ball.visible and not p._visual.visible and size > 1.3, "ground Needlecast starts as the large original yarn ball")
	check(Vector2(source.x,source.z).distance_to(Vector2(p.knit_moves._ball.global_position.x,p.knit_moves._ball.global_position.z)) < 0.001 and p.knit_moves._needle.global_position.distance_to(source) > 2, "ground yarn source stays still while the needle moves away")
	check(p.knit_moves._ball.scale.x < size and p.knit_moves._ball.basis.x.normalized().angle_to(turning.x.normalized()) > 0.1, "stationary yarn ball turns and shrinks as yarn is paid out")
	p.set_character("yeoyo")
	p.respawn(Transform3D(Basis.IDENTITY,Vector3(0,0.85,0)),0)
	for i in 35: p._physics_foot(InputFrame.new(),1.0/120)
	p.yeoyo_moves.hover_pose = true
	p.yeoyo_moves.physics_step(InputFrame.new(),1.0/120,false)
	check(not p.yeoyo_moves.hover_pose, "landing resets the horizontal pose")
	var floor_hook := TraversalAnchor.new()
	floor_hook.kind = TraversalAnchor.Kind.YOYO_HOOK
	add_child(floor_hook)
	floor_hook.position = Vector3(0,7,-3)
	var before_hook_y := p.position.y
	p.yeoyo_moves.physics_step(InputFrame.new(),1.0/120,true)
	for i in 60:
		p.yeoyo_moves.physics_step(InputFrame.new(),1.0/120,false)
		GameFeel.clear_player(p)
		if p.yeoyo_moves.hooked: break
	check(p.yeoyo_moves.hooked and p.position.y > before_hook_y + 0.6, "a ground hook catch lifts Yeo-Yo clear of the floor before swinging")
	p.set_character("knit")
	p.knit_moves._begin(p.knit_moves.State.UNRAVEL)
	check(absf(Engine.time_scale - 0.35) < 0.001, "ground Needlecast uses lighter bullet time")
	p.knit_moves.reset()
	check(is_equal_approx(Engine.time_scale, 1), "leaving ground Needlecast restores normal speed")
	GameFeel.clear_player(p)
	print("LATEST TRAVERSAL failed=", failed)
	get_tree().quit(failed)
