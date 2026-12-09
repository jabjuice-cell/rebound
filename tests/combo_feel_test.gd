extends Node
var failures := 0
var count := 0
var ticks := 0
class Probe extends Node:
	var ticks := 0
	func _physics_process(_delta: float) -> void: ticks += 1
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()
func verify(ok: bool, what: String) -> void:
	count += 1
	if not ok: failures += 1
	print("CHECK %s: %s" % ["OK" if ok else "FAIL", what])
func wait_real(seconds: float) -> void:
	var until := Time.get_ticks_usec() + int(seconds * 1000000)
	while Time.get_ticks_usec() < until:
		await get_tree().process_frame
func until_tick(source: ScriptedInputSource, target: int) -> void:
	var until := Time.get_ticks_usec() + 3000000
	while source.tick < target and Time.get_ticks_usec() < until:
		await get_tree().process_frame

func run() -> void:
	var board = load("res://scenes/levels/board_02_needle_rush.tscn").instantiate()
	board.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(board)
	board.set_physics_process(false)
	var p: Player = board.player
	p.set_physics_process(false)
	var probe := Probe.new()
	probe.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(probe)
	var auto_rt := ScriptedInputSource.new([
		{"from": 10, "to": 55, "input": "curl"},
		{"from": 25, "to": 45, "input": "jump"},
	])
	p.input_source = auto_rt
	p.set_physics_process(true)
	await until_tick(auto_rt, 20)
	verify(p.form == Player.Form.MARBLE and not p.charging and is_equal_approx(Engine.time_scale, 1), "ground RT still curls and rolls without charging")
	await until_tick(auto_rt, 35)
	verify(p.charging and not p.charge_on_ground and Engine.time_scale < 0.1, "RT alone automatically begins airborne charge without B")
	await until_tick(auto_rt, 59)
	verify(not p.charging and p._air_launch_committed and p.form == Player.Form.MARBLE, "releasing RT launches and stays curled before impact")
	p.set_physics_process(false)
	p.respawn(board.sections[0].spawn, 0)
	var ground_b := ScriptedInputSource.new([
		{"from": 10, "to": 35, "input": "curl"},
		{"from": 16, "to": 35, "input": "b"},
	])
	p.input_source = ground_b
	p.set_physics_process(true)
	await until_tick(ground_b, 24)
	verify(p.charging and p.charge_on_ground and is_equal_approx(Engine.time_scale, 1), "ground B charge retains its existing control and normal time")
	p.set_physics_process(false)
	p.respawn(board.sections[0].spawn, 0)
	p.input_source = HumanInputSource.new()
	p._set_form(Player.Form.MARBLE, true)
	p.position = Vector3(0, 20, 0)
	p.velocity = Vector3(20, 0, 0)
	p.charge_ready = false
	p._air_charge_armed = false
	var f := InputFrame.new()
	f.curl_held = true
	f.move = Vector2(0, -1)
	for i in 120: p._air_marble(f, 1.0 / 120.0)
	var turned := absf(Vector3.RIGHT.signed_angle_to(Vector3(p.velocity.x, 0, p.velocity.z).normalized(), Vector3.UP))
	verify(turned < deg_to_rad(60), "airborne ball cannot freely turn ninety degrees in one second")
	p.velocity = Vector3(20, 0, 0)
	f.move = Vector2(-1, 0)
	for i in 120: p._air_marble(f, 1.0 / 120.0)
	verify(p.velocity.x > 12, "pulling back in the air preserves most ball momentum")
	p.late_t = 0.01
	p._charge_begin(false)
	verify(p.late_t < 0, "a fresh charge cannot revive a stale late-perfect contact")
	verify(is_equal_approx(Engine.time_scale, 0.08), "air charge slows the entire world to eight percent")
	f.b_held = true
	f.charge_pitch = 1
	f.move = Vector2(0, -1)
	for i in 60:
		p._charge_update(f, 0.08 / 120.0, false)
		p._update_visuals(0.08 / 120.0)
	verify(p.charge_t >= 0.49, "charge fills in half a real-time second despite world slow motion")
	verify(p.charge_dir.y > 0.7, "launch direction includes controllable upward elevation")
	verify(p._visual.basis.y.normalized().dot(p.charge_dir) > 0.99 and p._limb_out > 0.95, "the full character aligns head-to-boots with the launch vector")
	verify(not p._arrow.visible, "air aiming hides the old small arrow")
	var old_pitch: float = board.rig.pitch
	Input.action_press("cam_up")
	await wait_real(0.04)
	verify(p.input_source.sample().charge_pitch > 0 and is_equal_approx(board.rig.pitch, old_pitch), "vertical aim input tilts the shot without rotating the camera")
	Input.action_release("cam_up")
	var old_yaw: float = board.rig.yaw
	Input.action_press("cam_right")
	await wait_real(0.12)
	Input.action_release("cam_right")
	verify(absf(board.rig.yaw - old_yaw) > 0.08, "manual camera orbit stays responsive during eight-percent slow motion")
	f.b_held = false
	f.curl_held = false
	p._charge_update(f, 0.08 / 120.0, false)
	verify(p.velocity.y > 20 and p.dash_t > 0 and p._air_launch_committed, "release launches along the actual three-dimensional model aim")
	verify(is_equal_approx(Engine.time_scale, 1), "release restores the prior world speed")
	await wait_real(0.10)
	var before := GameFeel.hit_stop_count
	p._combo("double")
	verify(GameFeel.hit_stop_count == before and not GameFeel.frozen, "double jumps never request hit-stop")
	p._combo("perfect")
	var stopped := probe.ticks
	var press := InputEventAction.new()
	press.action = "jump"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_real(0.02)
	var release := InputEventAction.new()
	release.action = "jump"
	release.pressed = false
	Input.parse_input_event(release)
	verify(probe.ticks == stopped and GameFeel.frozen, "combo hit-stop pauses other gameplay nodes for real time")
	await wait_real(0.09)
	var buffered := p.input_source.sample()
	verify(buffered.jump_pressed and buffered.jump_released, "a quick jump tap during the freeze survives until gameplay resumes")
	verify(not GameFeel.frozen and not get_tree().paused, "hit-stop ends without requiring a physics tick")
	p._charge_begin(false)
	p.charge_cling = Vector3.LEFT
	p._charge_contact_velocity = Vector3(10, 0, 0)
	var wall_tap := InputFrame.new()
	wall_tap.jump_pressed = true
	wall_tap.b_held = true
	wall_tap.curl_held = true
	p._charge_update(wall_tap, 0.08 / 120.0, false)
	verify(not p.charging and p.charge_ready and p.velocity.x < 0 and GameFeel.frozen, "A at a held wall contact earns a perfect kick and refreshes the next charge")
	GameFeel.set_menu_paused(true)
	await wait_real(0.1)
	verify(get_tree().paused, "hit-stop expiry never unpauses an open menu")
	GameFeel.set_menu_paused(false)
	p.respawn(board.sections[0].spawn, 0)
	verify(not GameFeel.frozen and is_equal_approx(Engine.time_scale, 1), "respawn clears slow motion and hit-stop")
	board.queue_free()
	await wait_real(0.02)
	verify(is_equal_approx(Engine.time_scale, 1), "leaving the level cannot leave time slowed")
	print("COMBO FEEL checks=%d failed=%d" % [count, failures])
	get_tree().quit(1 if failures else 0)
