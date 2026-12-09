extends Node
var failures := 0
func check(ok: bool, label: String) -> void:
	print("CHECK ","OK" if ok else "FAIL",": ",label)
	if not ok: failures += 1
func _ready() -> void: run.call_deferred()
func run() -> void:
	var level = load("res://scenes/levels/board_03_trio_relay.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	level.set_physics_process(false)
	var p: Player = level.player
	p.set_physics_process(false)
	for i in 3: await get_tree().physics_frame
	check(level.sections.size() == 4 and level.hooks.size() == 4 and level.panes.size() == 2, "relay builds four checkpoints, four hooks and two smash gates")
	check(level.level_id() == 3 and BoardBase.LEVEL_NAMES.has(3), "Trio Relay is registered in the level menu")
	p.respawn(level.sections[0].spawn,0)
	for i in 25: p._physics_foot(InputFrame.new(),1.0/120)
	var f := InputFrame.new()
	f.curl_held = true
	p.knit_moves.physics_step(f,1.0/120)
	GameFeel.clear_player(p)
	var start := p.position
	f.move = Vector2(0,-0.3)
	for i in 10: p.knit_moves.physics_step(f,1.0/120)
	var slow := p.position.distance_to(start)
	start = p.position
	f.move = Vector2(0,-1)
	for i in 10: p.knit_moves.physics_step(f,1.0/120)
	check(absf(p.position.distance_to(start)-slow) < 0.001 and slow > 0.99, "ground yarn travels at a constant twelve metres per simulation second regardless of forward stick pressure")
	start = p.position
	f.move = Vector2.RIGHT
	for i in 10: p.knit_moves.physics_step(f,1.0/120)
	check(p.position.distance_to(start) < 0.001, "steering without forward input stops the needle")
	f.move = Vector2(0,-1)
	p.knit_moves._thread_direction = Vector3.FORWARD
	for i in 100: p.knit_moves.physics_step(f,1.0/120)
	check(p.position.z < -6 and p.knit_moves.state == p.knit_moves.State.UNRAVEL, "actual needle collision fits through the relay aperture")
	p.knit_moves.physics_step(InputFrame.new(),1.0/120)
	for i in 65: p.knit_moves.physics_step(InputFrame.new(),1.0/120)
	check(p.knit_moves.state == p.knit_moves.State.WALK and p.knit_moves.last_result == "arrived", "the aperture exits safely restore Knit")
	p.set_character("yeoyo")
	p.position = Vector3(0,7,-26)
	p.velocity = Vector3(2,8,-14)
	p.move_and_slide()
	p.combo_n = 4
	p.charge_ready = true
	p.cycle_character(1)
	check(p.character == "taw" and p.combo_n == 4 and p._taw_jump_gate and p.velocity.z < -13, "airborne Yeo-Yo to Taw switching retains the chain and momentum and allows air charge")
	p._charge_begin(false)
	check(p.charging and Engine.time_scale < 0.1, "the switch can immediately enter Taw slow-motion charge")
	p._end_charge()
	for i in level.sections.size():
		level.enter_section(i,true)
		level._respawn()
		check(p.character == level.sections[i].role and p.position.distance_to(level.sections[i].spawn.origin) < 0.4, "checkpoint %d respawns with its starting role" % (i+1))
	for pair in [[0,1],[2,3]]:
		check(level.hooks[pair[0]].position.distance_to(level.hooks[pair[1]].position) < 18, "hook pair is within transfer range")
	level.finish()
	level._respawn()
	check(not level.finished, "retry after finishing reopens the final phrase")
	GameFeel.clear_player(p)
	print("TRIO RELAY failed=",failures)
	get_tree().quit(failures)
