extends InputSource
## Test-only driver: emits ordinary camera-relative inputs, never alters transforms or velocity.
var player: Player
var board: BoardBase
var stage := 0
var phase := "settle"
var age := 0
var total := 0
var recording: Array = []

func _init(p: Player, level: BoardBase, initial: int) -> void:
	player = p
	board = level
	stage = initial

func go(next: String) -> void:
	phase = next
	age = -1

func towards(point: Vector3) -> Vector2:
	var diff := point - player.position
	return Vector2(diff.x, diff.z).normalized()

func land_at(point: Vector3) -> Vector2:
	if player.form == Player.Form.MARBLE and not player.is_on_floor():
		return Vector2.ZERO
	var diff := Vector2(point.x - player.position.x, point.z - player.position.z)
	var vel := Vector2(player.velocity.x, player.velocity.z)
	var speed := vel.length()
	if speed > 1.0 and diff.length() < speed * speed / 65.0 + 0.9 and vel.dot(diff) > 0:
		return -vel.normalized()
	if diff.length() < 0.35 and speed < 1.0:
		return Vector2.ZERO
	return diff.normalized() * minf(1, diff.length() * 0.8)

func aim_landing(f: InputFrame, target: Vector3, speed: float) -> void:
	# Ordinary stick inputs, with a ballistic estimate for the new three-dimensional aim.
	f.move = towards(target)
	var distance := Vector2(target.x - player.position.x, target.z - player.position.z).length()
	var height := target.y + Player.MARBLE_RADIUS + 0.05 - player.position.y
	var lo := -1.0
	var hi := 1.0
	for i in 20:
		var angle := (lo + hi) * 0.5
		var vx := speed * cos(angle)
		var vy := speed * sin(angle)
		var dash_distance := vx * player.dash_time
		var after := maxf(0, distance - dash_distance) / (vx * player.dash_exit_mult)
		var rise := vy * minf(player.dash_time, distance / vx) + vy * player.dash_exit_mult * after
		var gl := minf(after, player.glide_time)
		rise -= 0.5 * Rules.gravity_down * player.glide_gravity * gl * gl
		if after > gl:
			var fall_time := after - gl
			rise -= Rules.gravity_down * player.glide_gravity * gl * fall_time + 0.5 * Rules.gravity_down * fall_time * fall_time
		if rise < height: lo = angle
		else: hi = angle
	f.charge_pitch = clampf(((lo + hi) * 0.5 - player.charge_elevation) / (1.8 / 120.0), -1, 1)

func tap_contact(f: InputFrame) -> void:
	if player.form != Player.Form.MARBLE or player.is_on_floor():
		return
	var hit := player._predict_contact(0.11)
	if not hit.is_empty() and float(hit.t) < 0.075 and not player.tapped:
		f.jump_pressed = true
		f.jump_held = true

func sample() -> InputFrame:
	var f := InputFrame.new()
	if board.current > stage and player.is_on_floor() and not player.charging:
		stage = board.current
		go("settle")
	if phase == "settle":
		var at: Vector3 = board.sections[stage].spawn.origin
		var diff := Vector2(at.x - player.position.x, at.z - player.position.z)
		f.curl_held = false
		f.move = diff.normalized() * minf(1, diff.length())
		if player.form == Player.Form.FOOT and player.is_on_floor() and diff.length() < 0.5 and Vector2(player.velocity.x, player.velocity.z).length() < 1:
			go("launch")
	else:
		match stage:
			0: _cast_on(f)
			1: _relay(f)
			2: _flywheel(f)
			3: _wall(f)
			4: _last(f)
	# Convert world directions into the same camera-relative input a person uses.
	var right := player.camera_basis.x
	var forward := -player.camera_basis.z
	right.y = 0
	forward.y = 0
	var world := Vector3(f.move.x, 0, f.move.y)
	f.move = Vector2(world.dot(right.normalized()), -world.dot(forward.normalized()))
	recording.append({"tick": total, "stage": stage, "phase": phase, "position": [player.position.x, player.position.y, player.position.z], "move": [f.move.x, f.move.y], "jump": f.jump_pressed, "jump_held": f.jump_held, "jump_released": f.jump_released, "charge_pitch": f.charge_pitch, "charge_pressed": f.b_pressed, "charge_released": f.b_released, "swing_pressed": f.checker_pressed, "curl": f.curl_held, "charge": f.b_held, "swing": f.checker_held, "hop_stamp": f.y_pressed})
	age += 1
	total += 1
	return f

func _cast_on(f: InputFrame) -> void:
	f.move = Vector2(0, -1)
	if phase == "launch":
		if player.position.z < -16:
			f.jump_pressed = true
			f.jump_held = true
			go("combo")
	elif phase == "combo":
		f.jump_held = age < 35 or (age >= 38 and age < 75)
		f.jump_pressed = age == 38
		f.y_pressed = age == 65
		f.curl_held = age >= 80 and age < 150
		if age >= 80:
			aim_landing(f, Vector3(3, -1, -44), player.ac_max)
			
		if age >= 150:
			go("catch")
	elif phase == "catch":
		f.curl_held = false
		f.move = land_at(Vector3(3, -1, -44))

func _relay(f: InputFrame) -> void:
	var target := Vector3(3, -5.5, -54)
	if phase in ["charge1", "catch1"]: target = Vector3(-2, -5.5, -76)
	elif phase in ["charge2", "catch2"]: target = Vector3(-2, 0, -94)
	f.move = land_at(target)
	tap_contact(f)
	if phase == "launch":
		f.curl_held = true
		if player.charging: go("drop_charge")
	elif phase == "drop_charge":
		f.curl_held = age < 75
		aim_landing(f, target, player.ac_max)
		if age >= 75: go("drop_catch")
	elif phase == "drop_catch":
		if player.velocity.y > 16: go("charge1")
	elif phase == "catch1":
		if player.velocity.y > 6: go("charge2")
	if phase in ["charge1", "charge2"]:
		var first := phase == "charge1"
		var start := 65 if first else 65
		var end := start + (110 if first else 60)
		f.move = towards(target)
		if not first and age < 50:
			var flat := Vector2(player.velocity.x, player.velocity.z)
			f.move = -flat.normalized() if flat.length() > 1 else Vector2.ZERO
		f.jump_pressed = age == (45 if first else 45)
		f.jump_held = age >= 45 and age < 70
		f.curl_held = age >= start and age < end
		if age >= start: aim_landing(f, target, player.ac_max)
		if age == end: go("catch1" if first else "catch2")

func _flywheel(f: InputFrame) -> void:
	if phase == "launch":
		f.curl_held = true
		var point := Vector3(-0.5, 0, -96.6)
		f.move = land_at(point)
		if Vector2(player.position.x + 0.5, player.position.z + 96.6).length() < 0.55:
			f.checker_pressed = true
			f.checker_held = true
			go("orbit")
	elif phase == "orbit":
		f.curl_held = true
		f.checker_held = true
		if player.velocity.z < -13 and absf(player.velocity.x) < 5:
			f.checker_held = false
			go("fling")
	elif phase == "fling":
		f.curl_held = false
		f.move = towards(Vector3(3, 0, -112))
		f.jump_pressed = age == 1
		f.jump_held = age < 30
		if player.position.distance_to(Vector3(3, 7, -112)) < 7.8 and not player.is_on_floor():
			f.checker_pressed = true
			f.checker_held = true
			go("pendulum")
	elif phase == "pendulum":
		f.curl_held = false
		f.move = Vector2(0, -1)
		f.checker_held = true
		f.checker_pressed = not player.latched
		if player.position.z < -113.5 and player.velocity.y > 2:
			f.checker_held = false
			go("swing_exit")
	elif phase == "swing_exit":
		f.move = towards(Vector3(4, 0, -131))
		if age >= 40:
			aim_landing(f, Vector3(4, 0, -132), lerpf(player.ac_min, player.ac_max, 20.0 / 60.0))
		# Uncurl gives a pop; the subsequent double jump extends the swing's height.
		f.jump_pressed = age == 15
		f.jump_held = age >= 15 and age < 45
		f.curl_held = age >= 35 and age < 60
		if age >= 60:
			go("catch")
	elif phase == "catch":
		f.curl_held = false
		f.move = land_at(Vector3(4, 0, -131))

func _wall(f: InputFrame) -> void:
	if phase == "launch":
		f.move = Vector2(1, -0.15)
		f.jump_pressed = age == 0
		f.jump_held = age < 36
		f.curl_held = age >= 38 and age < 95
		if age >= 95:
			go("wall_contact")
	elif phase == "wall_contact":
		f.curl_held = false
		f.move = Vector2(1, 0)
		tap_contact(f)
		if player.velocity.x < -10 and player.charge_ready:
			go("wall_exit")
	elif phase == "wall_exit":
		f.move = towards(Vector3(4, 3.5, -160))
		if age >= 75:
			aim_landing(f, Vector3(4, 3.5, -160), player.ac_max)
		f.jump_pressed = age == 35
		f.jump_held = age >= 35 and age < 70
		f.y_pressed = age == 65
		f.curl_held = age >= 70 and age < 135
		if age >= 135:
			go("catch")
	elif phase == "catch":
		f.curl_held = false
		f.move = land_at(Vector3(4, 4.5, -160))

func _last(f: InputFrame) -> void:
	if phase == "launch":
		f.move = Vector2(0, -1)
		if player.position.z < -160.7:
			f.b_pressed = true
			go("hatch")
	elif phase == "hatch":
		f.move = Vector2(0, -1)
		if player.position.z < -164:
			f.jump_pressed = true
			f.jump_held = true
			go("stamp")
	elif phase == "stamp":
		f.move = Vector2(0, -1) if player.position.z > -167 else Vector2.ZERO
		f.jump_held = age < 25
		if player.position.z <= -167:
			f.move = Vector2.ZERO
			f.y_pressed = not player.stamping and player.stamp_ready
		if player.position.y < 3:
			go("dive")
	elif phase == "dive":
		f.curl_held = true
		if player.charging: go("dive_charge")
	elif phase == "dive_charge":
		f.curl_held = age < 110
		f.charge_pitch = -1
		if age >= 110: go("dive_catch")
	elif phase == "dive_catch":
		tap_contact(f)
		if player.velocity.y > 16: go("final_combo")
	elif phase == "final_combo":
		f.move = towards(Vector3(-4, 3, -200))
		if age >= 120:
			aim_landing(f, Vector3(-4, 3, -200), player.ac_max)
		f.jump_pressed = age == 65
		f.jump_held = age >= 65 and age < 100
		f.y_pressed = age == 100
		f.curl_held = age >= 115 and age < 180
		if age >= 180:
			go("catch")

	elif phase == "catch":
		f.curl_held = false
		f.move = land_at(Vector3(-4, 3, -200))
