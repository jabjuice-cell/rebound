extends Node3D
var failures := 0
func check(ok: bool, label: String) -> void:
	print("CHECK ","OK" if ok else "FAIL",": ",label)
	if not ok: failures += 1
func solid(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.position = at
	return body
func _ready() -> void: run.call_deferred()
func run() -> void:
	solid(Vector3(0,-0.5,0),Vector3(80,1,80))
	var p := Player.new()
	add_child(p)
	p.set_physics_process(false)
	p.set_character("taw")
	p.velocity = Vector3.ZERO
	p._steer(Vector3.FORWARD,1.0/120,1)
	check(p.velocity.length() < 0.13, "Taw accelerates more gently from rest")
	p.velocity = Vector3(8,0,0)
	p._steer(Vector3.FORWARD,1.0/120,1)
	check(Vector3(8,0,0).angle_to(p.velocity) < 0.065, "Taw turns more gradually while rolling")
	var felt := solid(Vector3(20,0.2,0),Vector3(8,0.4,8))
	felt.add_to_group("felt")
	p.respawn(Transform3D(Basis.IDENTITY,Vector3(20,1.25,0)),0)
	for i in 35: p._physics_marble(InputFrame.new(),1.0/120)
	var rolling := InputFrame.new()
	rolling.move = Vector2(0,-1)
	for i in 30: p._physics_marble(rolling,1.0/120)
	check(p.velocity.z < -1, "gentler Taw acceleration still overcomes felt rolling resistance")
	p.set_character("yeoyo")
	p.respawn(Transform3D(Basis.IDENTITY,Vector3(-10,0.85,0)),0)
	for i in 30: p._physics_foot(InputFrame.new(),1.0/120)
	p.input_source = ScriptedInputSource.new([{ "from": 2, "to": 20, "input": "x" }])
	var max_height := 0.0
	var descending := false
	var saw_attack := false
	var furthest := 0.0
	var tether_visible := false
	var return_straight := true
	var return_roll := false
	var launch_speed := 0.0
	for i in 65:
		p._physics_process(1.0/120)
		GameFeel.clear_player(p)
		if p.yeoyo_moves.bashing:
			var old_phase: float = p.yeoyo_moves._bash_roll_phase
			p.yeoyo_moves.update_visual(1.0/120)
			if p.yeoyo_moves._bash_returning:
				return_straight = return_straight and absf(p.position.x + 10) < 0.001
				return_roll = return_roll or p.yeoyo_moves._bash_roll_phase < old_phase
			else: launch_speed = maxf(launch_speed, -p.velocity.z)
			tether_visible = tether_visible or p.yeoyo_moves._line.visible
			furthest = maxf(furthest, -p.position.z)
			saw_attack = true
			max_height = maxf(max_height,p.position.y)
			descending = descending or p.velocity.y < 0
	check(saw_attack and descending and max_height > 0.6 and furthest > 4.0 and furthest <= 4.21 and absf(p.position.z) < 0.15, "X swings forward in an arc and automatically returns to its starting point")
	check(launch_speed >= 18 and return_straight and return_roll, "faster outbound strike returns on a straight line with backward rolling")
	check(tether_visible, "the attack keeps a visible string attached during its forward and return travel")
	check(not p.yeoyo_moves.bashing and p.yeoyo_moves.bash_cooldown > 0, "the attack ends and holding X does not repeat it")
	p.respawn(Transform3D(Basis.IDENTITY,Vector3(0,0.85,0)),0)
	for i in 30: p._physics_foot(InputFrame.new(),1.0/120)
	var target := BashOpponent.new()
	target.position = Vector3(0,0.55,-2.2)
	add_child(target)
	for i in 3: await get_tree().physics_frame
	p.input_source = ScriptedInputSource.new([{ "from": 2, "to": 3, "input": "x" }])
	for i in 50:
		p._physics_process(1.0/120)
		GameFeel.clear_player(p)
	check(target.hits == 1 and target.health == 2, "the bash damages an actual opponent exactly once")
	check(absf(p.position.z) < 0.15, "hitting an opponent pulls Yeo-Yo back to the start instead of hopping onward")
	p.respawn(Transform3D(Basis.IDENTITY,Vector3(8,0.85,0)),0)
	for i in 30: p._physics_foot(InputFrame.new(),1.0/120)
	solid(Vector3(8,1.5,-1.2),Vector3(4,3,0.2))
	var guarded := BashOpponent.new()
	guarded.position = Vector3(8,0.55,-1.8)
	add_child(guarded)
	for i in 3: await get_tree().physics_frame
	p.input_source = ScriptedInputSource.new([{ "from": 2, "to": 3, "input": "x" }])
	for i in 50:
		p._physics_process(1.0/120)
		GameFeel.clear_player(p)
	check(guarded.hits == 0 and p.position.z > -1.2, "walls stop the bash and protect opponents behind them")
	var anchor := TraversalAnchor.new()
	anchor.kind = TraversalAnchor.Kind.YOYO_HOOK
	add_child(anchor)
	anchor.position = p.position + Vector3.UP * 5
	p.yeoyo_moves.hook = anchor
	p.yeoyo_moves.hooked = true
	p.latched = true
	p.rope_len = 5
	p.velocity = Vector3(2,0,-3)
	p.yeoyo_moves._begin_bash(InputFrame.new())
	check(p.yeoyo_moves._bash_anchor.distance_to(anchor.position) < 0.001 and p.yeoyo_moves.hooked, "attacking from a hook keeps the original string attachment")
	for i in 100:
		if p.yeoyo_moves.bashing: p.yeoyo_moves._bash_step(1.0/120)
		GameFeel.clear_player(p)
	check(not p.yeoyo_moves.bashing and p.yeoyo_moves.hooked and p.latched and p.yeoyo_moves.hook == anchor and p.velocity.distance_to(Vector3(2,0,-3)) < 0.001, "returning from the attack resumes the same hooked swing and its momentum")
	p.yeoyo_moves._begin_bash(InputFrame.new())
	p.cycle_character(1)
	check(not p.yeoyo_moves.bashing and p.character == "taw", "switching character clears the attack")
	GameFeel.clear_player(p)
	print("BASH TEST failed=",failures)
	get_tree().quit(failures)
