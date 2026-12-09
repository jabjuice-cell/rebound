extends Node3D
## Independent character fixtures. No production level is loaded or edited.
var checks := 0
var failures := 0
var world: Node3D
var p: Player
const Anchor = preload("res://scripts/player/characters/traversal_anchor.gd")
class LandingTap extends InputSource:
	var player: Player
	func _init(body: Player) -> void: player = body
	func sample() -> InputFrame:
		var frame := InputFrame.new()
		var hit := player._predict_contact(0.12)
		if player.velocity.y < 0 and not hit.is_empty() and hit.normal.y > 0.7 and hit.t < 0.075 and not player.tapped:
			frame.jump_pressed = true
			frame.jump_held = true
		return frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()
func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("CHECK %s: %s" % ["OK" if ok else "FAIL", label])
func real_wait(seconds: float) -> void:
	var end := Time.get_ticks_usec() + int(seconds * 1000000)
	while Time.get_ticks_usec() < end: await get_tree().process_frame
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
func clear_stop() -> void:
	if p != null: GameFeel.clear_player(p)
func solid(at: Vector3, size: Vector3, groups: Array = []) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	for group in groups: body.add_to_group(group)
	world.add_child(body)
	body.position = at
	return body
func anchor(at: Vector3, kind: int, label: String) -> Node3D:
	var socket := Anchor.new()
	socket.kind = kind
	socket.name = label
	world.add_child(socket)
	socket.position = at
	return socket
func player_at(role: String, at: Vector3) -> void:
	if p != null:
		clear_stop()
		p.queue_free()
		await frames(2)
	p = Player.new()
	p.character = role
	world.add_child(p)
	p.set_physics_process(false)
	p.respawn(Transform3D(Basis.IDENTITY, at), 0)
	await frames(3)
func knit_step(frame: InputFrame, n: int) -> void:
	for i in n:
		p.knit_moves.physics_step(frame, 1.0 / 120.0)
		p.knit_moves.update_visual(1.0 / 120.0)
		clear_stop()
func run() -> void:
	world = Node3D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	solid(Vector3(0, -0.5, 0), Vector3(240, 1, 240))
	await frames(3)
	await test_knit()
	await test_yeoyo()
	await test_taw()
	await test_blink()
	await test_character_cycle()
	clear_stop()
	print("CHARACTER MOVESETS checks=%d failed=%d" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func settle_knit(at: Vector3) -> void:
	p.respawn(Transform3D(Basis.IDENTITY, at), 0)
	for i in 25: p._physics_foot(InputFrame.new(), 1.0 / 120)

func spear_start(target: Vector3) -> void:
	p.position = Vector3(0, 3, 0)
	p.velocity = Vector3.ZERO
	p.move_and_slide()
	var f := InputFrame.new()
	f.curl_held = true
	f.aim_at = target
	p.knit_moves.physics_step(f, 1.0 / 120)

func test_knit() -> void:
	await player_at("knit", Vector3(0, 0.85, 0))
	await settle_knit(Vector3(0, 0.85, 0))
	var frame := InputFrame.new()
	frame.curl_held = true
	knit_step(frame, 1)
	verify(p.knit_moves.state == p.knit_moves.State.UNRAVEL and not p._visual.visible and p.form == Player.Form.FOOT, "ground RT starts the temporary yarn ball without a normal rolling mode")
	var start := p.position
	frame.move = Vector2(0, -1)
	knit_step(frame, 25)
	verify(p.position.z < start.z - 0.8 and is_equal_approx(p.position.y, start.y), "the player steers yarn horizontally while RT is held")
	p.knit_moves.update_visual(0.1)
	verify(Vector2(p.knit_moves._ball.global_position.x - p.position.x, p.knit_moves._ball.global_position.z - p.position.z).length() < 0.01 and p.position.distance_to(start) > 0.8, "the shrinking yarn ball moves with the controlled needle")
	verify(p.knit_moves._source_model != null and p.knit_moves._ball.mesh == null and p.knit_moves._needle.visible, "ground yarn uses Knit's original curled model and a visible controlled needle")
	verify(p.knit_moves._needle.scale.x < 0.7, "the controlled needle is smaller and sits ahead of the travelling ball")
	var heading: Vector3 = p.knit_moves._thread_direction
	frame.move = Vector2.RIGHT
	knit_step(frame, 1)
	verify(p.knit_moves._thread_direction.angle_to(heading) < 0.03, "yarn corners smoothly like sticky tape")
	p.knit_moves.update_visual(0.1)
	verify(p.knit_moves._ball.scale.x < 1.0 and p.knit_moves.yarn_left < 28, "ground yarn slowly turns and shrinks as length is spent")
	knit_step(InputFrame.new(), 1)
	verify(p.knit_moves.state == p.knit_moves.State.RAVEL and p.knit_moves.last_result == "arrived", "releasing ground RT ravels at a clear endpoint")
	knit_step(InputFrame.new(), 35)
	verify(p._visual.visible and p._shape.shape == p._capsule, "ravel restores the full bear and its walking collision")
	await settle_knit(Vector3(0, 0.85, 0))
	var origin := p.position
	frame = InputFrame.new()
	frame.curl_held = true
	knit_step(frame, 1)
	p.knit_moves.yarn_left = 0.001
	knit_step(frame, 1)
	verify(p.knit_moves.returned and p.position.distance_to(origin) < 0.01, "exhausting grounded yarn returns to the position where unravelling began")
	knit_step(InputFrame.new(), 35)
	var soft := solid(Vector3(0, 2, -8), Vector3(5, 6, 0.5), ["soft"])
	await frames(3)
	await settle_knit(Vector3(0, 0.85, 0))
	frame = InputFrame.new()
	frame.curl_held = true
	frame.move = Vector2(0, -1)
	knit_step(frame, 240)
	verify(p.knit_moves.state == p.knit_moves.State.UNRAVEL and not p.knit_moves._cast_authorized, "ground-steered yarn cannot attach even when its needle touches soft material")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), 0)
	await spear_start(Vector3(0, 3.5, -8))
	verify(p.knit_moves.state == p.knit_moves.State.AIM and p.pin_aiming and Engine.time_scale < 0.1, "airborne RT draws the spear and enters deep slow motion")
	var look := InputFrame.new()
	look.curl_held = true
	look.aim_look = Vector2(1, -1)
	var old_direction: Vector3 = p.knit_moves._aim_direction
	for i in 90: p.knit_moves.physics_step(look, 1.0 / 120)
	p.knit_moves.update_visual(0.08 / 120)
	verify(p.knit_moves._aim_direction.y > 0.9 and p.knit_moves._aim_direction.dot(old_direction) < 0.5, "right-stick spear aim turns freely around the bear and nearly vertically upward")
	verify(absf(p._visual.rotation.x) > 0.05 and absf(p._visual.rotation.z) > 0.01, "the whole bear pitches and banks responsively during bullet-time aim")
	p.knit_moves._aim_heading = Vector3.FORWARD
	p.knit_moves._aim_pitch = 0
	look.aim_look = Vector2(1, 0)
	for i in 145: p.knit_moves.physics_step(look, 1.0 / 120)
	verify(p.knit_moves._aim_direction.dot(Vector3.FORWARD) < -0.99, "spear aim can rotate all the way behind Knit without camera or heading limits")
	look.aim_look = Vector2(0, 1)
	for i in 110: p.knit_moves.physics_step(look, 1.0 / 120)
	verify(p.knit_moves._aim_direction.y < -0.99, "spear aim can point almost straight down as well as up")
	# Restore the deterministic soft-target shot after the full-direction aim check.
	look.aim_look = Vector2.ZERO
	p.knit_moves._aim_pitch = 0
	p.knit_moves._aim_heading = Vector3.FORWARD
	look.aim_at = Vector3(0, 3.5, -8)
	p.knit_moves.physics_step(look, 1.0 / 120)
	frame = InputFrame.new()
	frame.curl_held = true
	frame.jump_pressed = true
	frame.aim_at = Vector3(0, 3.5, -8)
	p.knit_moves.physics_step(frame, 1.0 / 120)
	verify(p.knit_moves.state == p.knit_moves.State.AIM, "A and holding RT never fire the yarn spear")
	knit_step(InputFrame.new(), 1)
	verify(p.knit_moves.state == p.knit_moves.State.SPEAR and is_equal_approx(Engine.time_scale, 1), "only releasing airborne RT throws Needlecast and restores time")
	verify(p._visual.visible and p._shape.shape == p._capsule and not p.knit_moves._ball.visible, "Knit remains a bear while the needle is flying before attachment")
	var launch_y: float = p.knit_moves._projectile_velocity.y
	knit_step(InputFrame.new(), 10)
	verify(p.knit_moves._projectile_velocity.y < launch_y - 0.5, "the released spear follows a gravity-driven arc")
	var saw_pull := false
	var grounded_shrink := false
	var traced_arc := false
	var body_waited := true
	var pull_start := Vector3.ZERO
	for i in 360:
		if p.knit_moves.state == p.knit_moves.State.PULL:
			if not saw_pull: pull_start = p.position
			saw_pull = true
			body_waited = body_waited and p.position.distance_to(pull_start) < 0.01
			traced_arc = traced_arc or (p.knit_moves._trace_points.size() > 5 and p.knit_moves._path.size() > 10)
			p.knit_moves.update_visual(1.0 / 120)
			grounded_shrink = p.knit_moves._ball.visible and absf(p.knit_moves._ball.global_position.y - p.knit_moves._ball.scale.x * 0.5) < 0.015
		knit_step(InputFrame.new(), 1)
		if p.knit_moves.state == p.knit_moves.State.RAVEL: break
	verify(p.knit_moves.last_result == "arrived" and p.position.z < -6.5, "the arcing yarn spear sticks into soft material and ravels at its end")
	verify(saw_pull and p.position.distance_to(pull_start) > 1, "only a soft Needlecast attachment curls Knit and starts travel towards the target")
	verify(traced_arc and body_waited, "attached yarn follows the recorded flight arc while Knit waits to reform at the endpoint")
	verify(grounded_shrink, "the spinning shrinking yarn ball keeps its bottom on the floor throughout travel")
	soft.queue_free()
	await frames(3)
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), 0)
	await spear_start(Vector3(0, 40, -10))
	knit_step(InputFrame.new(), 1)
	origin = p.knit_moves._origin.origin
	p.knit_moves.yarn_left = 0.001
	knit_step(InputFrame.new(), 1)
	verify(p.knit_moves.returned and p.position.distance_to(origin) < 0.01, "exhausting spear yarn returns exactly to the release position")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), 0)
	await spear_start(Vector3(0, 3, -10))
	p.knit_moves.cancel_for_blink()
	verify(not p.charging and not p.pin_aiming and is_equal_approx(Engine.time_scale, 1), "cancelling spear aim for blink restores time and the bear")
	p._charge_begin(false)
	verify(not p.charging and not p.can("charge"), "Knit's spear aim cannot become a marble dash")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)), 0)
	await spear_start(Vector3(0, -20, -40))
	knit_step(InputFrame.new(), 1)
	for i in 180:
		knit_step(InputFrame.new(), 1)
		if p.knit_moves.returned: break
	verify(p.knit_moves.returned and p.knit_moves._cast_distance <= 12.001, "a diving Needlecast cannot travel beyond its finite twelve-metre arc budget")
	# Pass a real narrow aperture under player control, then ravel beyond it.
	var x := 40.0
	solid(Vector3(x - 1.65, 1.2, -3), Vector3(2.7, 4, 0.6))
	solid(Vector3(x + 1.65, 1.2, -3), Vector3(2.7, 4, 0.6))
	solid(Vector3(x, -0.225, -3), Vector3(0.6, 1.55, 0.6))
	solid(Vector3(x, 2.075, -3), Vector3(0.6, 1.85, 0.6))
	await frames(3)
	await settle_knit(Vector3(x, 0.85, 0))
	frame = InputFrame.new()
	frame.curl_held = true
	frame.move = Vector2(0, -1)
	knit_step(frame, 165)
	verify(p.position.z < -5 and p.knit_moves.state == p.knit_moves.State.UNRAVEL, "player-controlled yarn fits through a hole too small for the bear")
	knit_step(InputFrame.new(), 1)
	verify(p.knit_moves.last_result == "arrived", "releasing beyond the hole safely ravels the bear")

func test_yeoyo() -> void:
	await player_at("yeoyo", Vector3(-20, 3, 1))
	var socket := anchor(Vector3(-20, 9, -5), 2, "yoyo_hook")
	await frames(3)
	var frame := InputFrame.new()
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
	verify(p.yeoyo_moves.casting and not p.latched and p.form == Player.Form.FOOT, "RT casts Yeo-Yo's cord without entering roll mode")
	for i in 40:
		p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
		clear_stop()
		if p.yeoyo_moves.hooked: break
	verify(p.yeoyo_moves.hooked and p.latched, "holding RT attaches the travelling cord to the hook")
	var offset: Vector3 = p.position - socket.position
	var energy_before: float = 0.5 * p.velocity.length_squared() + Rules.gravity_up * (offset.y + p.rope_len)
	for i in 120: p.yeoyo_moves._swing(InputFrame.new(), 1.0 / 120)
	offset = p.position - socket.position
	var energy_after: float = 0.5 * p.velocity.length_squared() + Rules.gravity_up * (offset.y + p.rope_len)
	verify(energy_after <= energy_before + 0.5 and p.position.distance_to(socket.position) <= p.rope_len + 0.02, "an unpumped physical swing respects the rope and loses energy rather than generating speed")
	frame.move = Vector2(0, -1)
	for i in 75: p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
	verify(p.position.distance_to(socket.position) <= p.rope_len + 0.1, "RT swing respects the rope length")
	var release_velocity := p.velocity
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	clear_stop()
	verify(p.velocity.distance_to(release_velocity) < 0.01, "releasing a physical swing preserves velocity without adding speed or upward lift")
	verify(not p.latched and p.yeoyo_moves.has_flung and p.velocity.length() > 3, "releasing RT flings Yeo-Yo with carried momentum")
	var before_reel := p.velocity
	var reel_dir: Vector3 = (socket.position - p.position).normalized()
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
	clear_stop()
	verify(not p.yeoyo_moves.reel_ready and (p.velocity - before_reel).dot(reel_dir) > 6.9, "fresh RT after a fling reels once towards the actual hook")
	var after_reel := p.velocity
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
	verify(p.velocity.distance_to(after_reel) < 0.01, "holding RT cannot repeatedly apply the reel impulse")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(-20, 15, 12)), 0)
	p.velocity = Vector3(8, -2, -4)
	p.move_and_slide()
	frame = InputFrame.new()
	frame.jump_held = true
	var at := p.position
	var before_v := p.velocity
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	p._update_visuals(1.0 / 120)
	p.yeoyo_moves.update_visual(1.0 / 120)
	verify(p.yeoyo_moves.sleeping and p.position.y < at.y and p.velocity.y < 0, "holding A hovers while continuing to descend and travel")
	verify(p.velocity.y > before_v.y - Rules.gravity_down / 120 and p.velocity.x > 7, "hover slightly reduces falling acceleration and preserves horizontal momentum")
	verify(absf(p._body.rotation.z - PI * 0.5) < 0.01 and absf(p._yo_wheel.rotation.x) > 0.5, "hover lays Yeo-Yo on his side and rapidly spins the flat disc")
	frame.jump_held = false
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	verify(not p.yeoyo_moves.sleeping, "releasing A immediately ends hover")
	p.velocity.y = 3
	frame.jump_held = true
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	verify(not p.yeoyo_moves.sleeping and p.velocity.y <= 3, "hover cannot add lift to a rising jump")
	verify(is_equal_approx(p.roll_accel, 14.4) and is_equal_approx(p.turn_rate, 11.2) and is_equal_approx(p.roll_max_speed, 7), "Yeo-Yo rolls at Button speed with matching acceleration and turning")
	p.curl_toggled = true
	frame = InputFrame.new()
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	p._physics_foot(frame, 1.0 / 120)
	verify(p.form == Player.Form.MARBLE and not p.yeoyo_moves.casting, "RB ball toggle rolls independently of the RT hook")
	p.curl_toggled = false
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(-20, 0.85, 12)), 0)
	for i in 35: p._physics_foot(InputFrame.new(), 1.0 / 120)
	frame = InputFrame.new()
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, true)
	p._physics_foot(frame, 1.0 / 120)
	verify(p.form == Player.Form.MARBLE and p.yeoyo_moves._ground_roll and not p.yeoyo_moves.casting, "holding ground RT starts the slow roll instead of casting a hook")
	p.velocity = Vector3(2, 0, 0)
	p._fx_t = 0.15
	p.yeoyo_moves.update_visual(1.0 / 120)
	verify(absf(p._body.rotation.z) > 0.1, "slow roll has Button's pronounced rocking wobble")
	p.yeoyo_moves.physics_step(frame, 1.0 / 120, false)
	p._physics_marble(frame, 1.0 / 120)
	verify(p.form == Player.Form.FOOT and not p.yeoyo_moves._ground_roll, "releasing a ground RT hold uncurls Yeo-Yo")
	socket.queue_free()

func until_tick(source: ScriptedInputSource, target: int) -> void:
	var end := Time.get_ticks_usec() + 4000000
	while source.tick < target and Time.get_ticks_usec() < end: await get_tree().process_frame

func test_taw() -> void:
	await player_at("taw", Vector3(0, 0.85, 35))
	verify(p.form == Player.Form.MARBLE and p._shape.shape == p._sphere, "Taw spawns as a marble with a sphere collider")
	p._set_form(Player.Form.FOOT)
	verify(p.form == Player.Form.MARBLE, "Taw cannot uncurl into a pawn")
	p._charge_begin(true)
	verify(p.charging and p.charge_on_ground and is_equal_approx(Engine.time_scale, 1), "Taw can charge on the ground without airborne slow motion")
	p._end_charge()
	p._charge_begin(false)
	verify(not p.charging, "Taw airborne charge still requires a jump")
	for i in 35: p._physics_marble(InputFrame.new(), 1.0 / 120)
	p.late_t = -1
	var ground_input := ScriptedInputSource.new([{ "from": 2, "to": 78, "input": "curl" }])
	p.input_source = ground_input
	p.set_physics_process(true)
	await until_tick(ground_input, 40)
	verify(p.charging and p.charge_on_ground and not p._air_launch_committed, "ground RT holds charge until release")
	await until_tick(ground_input, 80)
	verify(not p.charging and Vector2(p.velocity.x, p.velocity.z).length() > 20, "releasing ground RT fires a charged ground launch")
	p.set_physics_process(false)
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 35)), 0)
	for i in 35: p._physics_marble(InputFrame.new(), 1.0 / 120)
	p.late_t = -1
	var input := ScriptedInputSource.new([
		{"from": 10, "to": 30, "input": "curl"},
		{"from": 16, "to": 18, "input": "b"},
		{"from": 20, "to": 28, "input": "jump"},
		{"from": 35, "to": 75, "input": "curl"},
		{"from": 35, "to": 75, "input": "pitch", "value": -0.4},
		{"from": 45, "to": 46, "input": "jump"},
	])
	p.input_source = input
	p.set_physics_process(true)
	await until_tick(input, 13)
	verify(p.charging and p.charge_on_ground, "holding ground RT starts Taw charge")
	await until_tick(input, 18)
	verify(not p.charging and p.king_cooldown > 0, "B blinks and cleanly cancels the ground RT charge")
	await until_tick(input, 26)
	verify(not p.charging and p.velocity.y > 0, "holding RT before A still performs a normal ball jump")
	await until_tick(input, 43)
	verify(p.charging and Engine.time_scale < 0.1 and p.velocity.y < 0 and p.velocity.y > -0.5, "a fresh RT press after jumping charges Taw while only slowly falling")
	await until_tick(input, 52)
	p._update_visuals(0.08 / 120)
	verify(p.charging and not p._air_launch_committed, "A while charging does not initiate the launch")
	verify(p._body.scale.y > p._body.scale.x * 2.5 and not p._limbs_root.visible, "Taw's aimed pose is a thin oblong marble without limbs")
	await until_tick(input, 79)
	verify(not p.charging and p._air_launch_committed and p.form == Player.Form.MARBLE, "only RT release launches, and Taw remains a marble")
	p.input_source = LandingTap.new(p)
	var until := Time.get_ticks_usec() + 4000000
	while p.taw_landing_combos == 0 and Time.get_ticks_usec() < until: await get_tree().process_frame
	verify(p.taw_landing_combos == 1 and p.velocity.y > 0, "a correctly timed A after the dash creates a large launch-landing combo jump")
	verify(get_tree().get_nodes_in_group("taw_landing_ring").size() >= 2, "the timed jump emits circular ground blink rings")
	p.set_physics_process(false)
	clear_stop()
	p.velocity = Vector3(20, 0, 0)
	p._steer(Vector3.FORWARD, 1.0 / 120, 1)
	verify(p.velocity.x > 19 and absf(p.velocity.z) < 2, "Taw uses the earlier Knit turning instead of instant airborne redirection")
	p.velocity = Vector3(0, 0, -30)
	p.dash_t = 0.2
	var committed := InputFrame.new()
	committed.move = Vector2.RIGHT
	p._air_marble(committed, 1.0 / 120)
	verify(is_zero_approx(p.velocity.x) and is_equal_approx(p.velocity.z, -30), "Taw cannot steer a committed charged launch")
	p._taw_launch_ready = true
	p._rebound(Vector3(0, -8, 0), Vector3.UP, Player.Grade.PERFECT, null)
	clear_stop()
	verify(p.velocity.y < 12, "a slow landing rebound has the earlier Knit boost without a forced five-metre jump")
	# A real physics collision against a glass fixture, at dash speed.
	var builder := LevelBuilder.new(world)
	var glass := builder.glass(-2, 2, 0, 5, -6, -6.2)
	await frames(3)
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0)), 0)
	p.velocity = Vector3(0, 0, -30)
	p.dash_t = 0.3
	p.glide_t = 1
	for i in 35:
		p._physics_marble(InputFrame.new(), 1.0 / 120)
		clear_stop()
	verify(glass.collision_layer == 0 and p.position.z < -6.2, "Taw's charged dash smashes through glass without an A tap")
	# Late A gets the same landing combo; a press outside the window is only a normal jump.
	p.position = Vector3(0, 0.52, 35)
	p.velocity = Vector3.DOWN
	for i in 8: p._physics_marble(InputFrame.new(), 1.0 / 120)
	p._taw_launch_ready = true
	p._taw_landing_pending = true
	p.late_t = 0.06
	p.late_v = Vector3(5, -8, 0)
	p.late_n = Vector3.UP
	var count_before := p.taw_landing_combos
	var tap := InputFrame.new()
	tap.jump_pressed = true
	p._physics_marble(tap, 1.0 / 120)
	clear_stop()
	verify(p.taw_landing_combos == count_before + 1 and p.velocity.y > 0, "a slightly late A still earns the post-launch landing combo")
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 35)), 0)
	for i in 20: p._physics_marble(InputFrame.new(), 1.0 / 120)
	p._taw_launch_ready = true
	p._taw_landing_pending = true
	p.late_t = 0.17
	count_before = p.taw_landing_combos
	p._physics_marble(tap, 1.0 / 120)
	clear_stop()
	verify(p.taw_landing_combos == count_before and not p._taw_launch_ready and p.velocity.y < 13, "an out-of-window A cannot claim a landing combo")
	var felt := solid(Vector3(100, 2, 100), Vector3(1, 1, 1), ["felt"])
	p._taw_launch_ready = true
	count_before = p.taw_landing_combos
	p._rebound(Vector3(10, -8, 0), Vector3.UP, Player.Grade.PERFECT, felt)
	clear_stop()
	verify(p.taw_landing_combos == count_before + 1 and p.velocity.y > 0, "Taw timed launch landing also works on soft felt")
	felt.queue_free()
	var wall := solid(Vector3(0, 2, -12), Vector3(8, 7, 0.5))
	await frames(3)
	p.position = Vector3(0, 2, -8)
	p.velocity = Vector3(0, 0, -30)
	p.dash_t = 0.3
	p.glide_t = 1
	for i in 30:
		p._physics_marble(InputFrame.new(), 1.0 / 120)
		clear_stop()
	verify(p.velocity.z > 8 and p.velocity.z < 20 and p.velocity.y <= 0, "Taw wall rebound loses speed and adds no upward lift")
	for normal in [Vector3.UP, Vector3.RIGHT]:
		for grade in [Player.Grade.GOOD, Player.Grade.PERFECT]:
			var incoming: Vector3 = -normal * 20 + Vector3.FORWARD * 5
			p._rebound(incoming, normal, grade, null)
			clear_stop()
			verify(p.velocity.length_squared() < incoming.length_squared(), "Taw restitution dissipates energy for normal %s grade %d" % [normal, grade])
	p.respawn(Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 35)), 0)
	verify(p.form == Player.Form.MARBLE and not p.charging and is_equal_approx(Engine.time_scale, 1), "respawn restores Taw's permanent ball form and clears charge state")
	p.curl_toggled = true
	p.set_character("knit")
	verify(p.form == Player.Form.FOOT and not p.can("charge") and not p.curl_toggled, "switching from Taw restores Knit's bear-only kit")
	p.set_character("yeoyo")
	verify(not p.can("charge") and p.can("hook") and is_equal_approx(p.roll_accel, 14.4), "switching to Yeo-Yo selects his own tuning and hook kit")
	wall.queue_free()

func test_blink() -> void:
	for role in ["knit", "yeoyo", "taw"]:
		await player_at(role, Vector3(0, 3, 50))
		var input := ScriptedInputSource.new([{ "from": 2, "to": 3, "input": "b" }])
		p.input_source = input
		p.set_physics_process(true)
		await until_tick(input, 22)
		p.set_physics_process(false)
		verify(p.position.z < 49 and p.king_cooldown > 0 and not p.charging, "%s can blink with B in its native form" % role)
		clear_stop()
	for role in ["knit", "yeoyo", "taw"]:
		await player_at(role, Vector3(0, 3, 50))
		if role == "knit":
			var aim := InputFrame.new()
			aim.curl_held = true
			p.knit_moves.physics_step(aim, 1.0 / 120)
		elif role == "taw":
			p._taw_jump_gate = true
			p._charge_begin(false)
		else:
			p.yeoyo_moves.sleeping = true
			p.yeoyo_moves._sleep_velocity = Vector3(0, 2, -3)
		var input := ScriptedInputSource.new([
			{ "from": 0, "to": 25, "input": "curl" },
			{ "from": 2, "to": 3, "input": "b" }])
		p.input_source = input
		p.set_physics_process(true)
		await until_tick(input, 22)
		p.set_physics_process(false)
		verify(p.king_cooldown > 0 and not p.charging and not p.pin_aiming and not p.yeoyo_moves.sleeping and is_equal_approx(Engine.time_scale, 1), "%s blink interrupts its held airborne ability and restores normal time" % role)
		clear_stop()


func test_character_cycle() -> void:
	for pair in [[JOY_BUTTON_LEFT_SHOULDER, "character_previous"], [JOY_BUTTON_RIGHT_SHOULDER, "character_next"]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[0]
		event.pressed = true
		verify(event.is_action(pair[1]) and not event.is_action("curl_toggle") and not event.is_action("tool_wheel"), "shoulder %d cycles character without a roll toggle or tool wheel conflict" % pair[0])
	await player_at("knit", Vector3(0, 0.85, 75))
	var input := ScriptedInputSource.new([
		{ "from": 2, "to": 12, "input": "character_next" },
		{ "from": 16, "to": 17, "input": "character_next" },
		{ "from": 22, "to": 23, "input": "character_next" },
		{ "from": 28, "to": 29, "input": "character_previous" },
		{ "from": 34, "to": 35, "input": "character_previous" },
		{ "from": 40, "to": 41, "input": "character_previous" },
	])
	p.input_source = input
	p.set_physics_process(true)
	await until_tick(input, 5)
	verify(p.character == "yeoyo" and not p.curl_toggled and not p.wheel_open, "RB changes Knit to Yeo-Yo without triggering old bumper actions")
	await until_tick(input, 14)
	verify(p.character == "yeoyo", "holding a cycle button changes character only once")
	await until_tick(input, 19)
	verify(p.character == "taw", "RB changes Yeo-Yo to Taw")
	await until_tick(input, 25)
	verify(p.character == "knit" and p.global_position.y > 0.8, "RB wraps Taw to Knit without embedding the walking capsule in the floor")
	await until_tick(input, 31)
	verify(p.character == "taw", "LB wraps Knit backward to Taw")
	await until_tick(input, 37)
	verify(p.character == "yeoyo", "LB changes Taw backward to Yeo-Yo")
	await until_tick(input, 43)
	verify(p.character == "knit", "LB changes Yeo-Yo backward to Knit")
	p.set_physics_process(false)
	p.cycle_character(-1)
	p._taw_jump_gate = true
	p._charge_begin(false)
	p.cycle_character(1)
	verify(p.character == "knit" and not p.charging and is_equal_approx(Engine.time_scale, 1), "character cycling clears a charged aim and restores normal time")
