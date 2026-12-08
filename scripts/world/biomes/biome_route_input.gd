class_name BiomeRouteInput
extends ScriptedInputSource
## Deterministic route driver. Only emits normal InputFrames to the real controller.
## Records its entire input stream so any route can be replayed and inspected.
var player: Player
var route: Array
var index := 1
var age := 0
var action_age := 0
var airborne := false
var jumped := false
var jump_tick := 0
var done := false
var used_swing := false
var used_ball := false
var used_paint := false
var used_bounce := false
var used_tape := false
var used_charge := false
var used_launch := false
var used_blink := false
var was_charging := false
var settle_ticks := 0
var tape_path: Array = []
var tape_index := 0
var recording: Array = []
var run: float

func _init(p: Player, points: Array) -> void:
	player = p
	route = points
	run = float(Rules.physics.foot.run_speed)

## Distance from a pad's centre to its edge along a world-space direction (pads may be turned rectangles or rounds).
static func ray_edge(pad: Dictionary, dir: Vector2) -> float:
	var w := float(pad.get("width", 6.0))
	if pad.get("shape", "rect") == "round": return w * 0.5
	var local := Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, -float(pad.get("yaw", 0.0)))
	return minf(w * 0.5 / maxf(absf(local.x), 0.001), float(pad.get("depth", w)) * 0.5 / maxf(absf(local.z), 0.001))

func sample() -> InputFrame:
	var f := _next_frame()
	if player.form == Player.Form.MARBLE: used_ball = true
	if player.taping: used_tape = true
	if player.charging: used_charge = true
	if player.zip_ticks > 0: used_blink = true
	if was_charging and not player.charging and Vector2(player.velocity.x, player.velocity.z).length() > float(Rules.physics.marble.roll_max_speed): used_launch = true
	was_charging = player.charging
	# Route coordinates are world-space; the real controller still receives camera-relative stick input.
	var world_move := Vector3(f.move.x, 0, f.move.y)
	var right := player.camera_basis.x
	right.y = 0
	var forward := -player.camera_basis.z
	forward.y = 0
	f.move = Vector2(world_move.dot(right.normalized()), -world_move.dot(forward.normalized()))
	recording.append({"tick": age, "move": [f.move.x, f.move.y], "jump_pressed": f.jump_pressed, "jump_held": f.jump_held, "jump_released": f.jump_released, "curl_held": f.curl_held, "ball_held": f.ball_held, "checker_pressed": f.checker_pressed, "checker_held": f.checker_held, "checker_released": f.checker_released, "b_pressed": f.b_pressed, "b_held": f.b_held, "b_released": f.b_released, "select_tool": f.select_tool, "position": [player.position.x, player.position.y, player.position.z], "on_floor": player.is_on_floor()})
	age += 1
	return f

func _next_frame() -> InputFrame:
	var f := InputFrame.new()
	if done or route.size() < 2: return f
	if settle_ticks > 0:
		settle_ticks -= 1
		return f
	var target: Dictionary = route[index]
	var prev: Dictionary = route[index - 1]
	var pos: Vector3 = target.pos
	var delta := Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z)
	var distance := delta.length()
	var mode: String = target.get("mode", "jump")
	if OS.get_environment("RB_DBG") != "" and age % 20 == 0: print("DBG i=%d mode=%s aa=%d pos=%s tgt=%s floor=%s vel=%s form=%d" % [index, mode, action_age, player.global_position.snapped(Vector3.ONE*0.01), pos.snapped(Vector3.ONE*0.01), player.is_on_floor(), player.velocity.snapped(Vector3.ONE*0.1), player.form])
	if distance < 0.6 and absf(player.global_position.y - pos.y - 0.85) < 0.5 and player.is_on_floor():
		if mode == "charge" or (index + 1 < route.size() and route[index + 1].get("mode", "") == "charge"): settle_ticks = 60
		index += 1
		action_age = 0
		jumped = false
		airborne = false
		tape_path.clear()
		tape_index = 0
		if index >= route.size():
			done = true
			return f
		return _next_frame()
	var dir := delta.normalized()
	f.move = dir * minf(1.0, distance * 3.0 / run)
	if mode in ["jump", "swing"] and distance > 0.6: f.move = dir * clampf(distance * 3.0 / run, 0.6, 1.0)  # stay above the stick deadzone
	var source: Vector3 = prev.pos
	var travel := Vector2(pos.x - source.x, pos.z - source.z).normalized()
	var from_center := Vector2(player.global_position.x - source.x, player.global_position.z - source.z).dot(travel)
	var edge := ray_edge(prev, travel)
	if mode == "walk": return f
	if mode in ["duck", "roll_down", "scarf"]:
		f.ball_held = true
		return f
	if mode == "thread":
		if action_age == 0 and from_center >= Vector2(pos.x - source.x, pos.z - source.z).length() * 0.5 - 1.0:
			f.b_pressed = true
			f.b_held = true
			action_age = 1
		return f
	if mode == "cut":
		f.select_tool = "scissors"
		if action_age == 0 and from_center >= Vector2(pos.x - source.x, pos.z - source.z).length() * 0.5 - 1.25:
			action_age = 1
		if action_age > 0 and action_age < 420:
			f.move = Vector2.ZERO
			f.checker_pressed = action_age == 8
			f.checker_held = action_age == 8
			action_age += 1
		return f
	if mode == "tape":
		f.select_tool = "tape"
		if player.taping:
			tape_path = player.tape_points.duplicate()
			tape_path.append(player.tape_head)
		if action_age == 0 and from_center >= edge - 1.0: action_age = 1
		if action_age > 0 and action_age < 420:
			f.move = Vector2.ZERO
			f.checker_pressed = action_age == 8
			f.checker_held = action_age == 8
			action_age += 1
		elif not tape_path.is_empty():
			# The real tool seeks a near corner, so walk the bridge it actually laid.
			# Reading its visible ribbon supplies steering targets, never movement overrides.
			while tape_index < tape_path.size():
				var to_tape: Vector3 = tape_path[tape_index] - player.global_position
				if Vector2(to_tape.x, to_tape.z).length() > 0.45: break
				tape_index += 1
			if tape_index < tape_path.size():
				var tape_delta: Vector3 = tape_path[tape_index] - player.global_position
				f.move = Vector2(tape_delta.x, tape_delta.z).normalized() * minf(1.0, Vector2(tape_delta.x, tape_delta.z).length() * 3.0 / run)
		return f
	if mode == "paint":
		f.select_tool = "paint"
		action_age += 1
		if action_age < 30:
			f.move = Vector2.ZERO
			f.checker_pressed = action_age == 8
			return f
		f.ball_held = true
		for pad in player.get_tree().get_nodes_in_group("paintable"):
			if pad.get("painted"): used_paint = true
		if player.velocity.y > sqrt(2.0 * Rules.gravity_up * float(Rules.physics.foot.jump_height)):
			used_bounce = true
		# Curling onto a newly painted pad can register an impact. Let that tap window
		# expire before the deliberate hop, rather than accidentally calling a perfect rebound.
		f.jump_pressed = action_age == 100 and player.is_on_floor()
		f.jump_held = action_age >= 100 and action_age < 165
		if player.global_position.y > pos.y + Player.MARBLE_RADIUS + 0.05: airborne = true
		if not airborne: f.move = Vector2.ZERO
		if airborne and player.is_on_floor() and player.global_position.y > pos.y: f.ball_held = false
		return f
	if mode == "roll" or mode == "charge":
		f.ball_held = true
		if mode == "roll" and distance < 1.5 and not player.is_on_floor():
			action_age += 1  # ticks spent bouncing over the target
			if action_age > 360 and player.velocity.y < 0.0:
				f.ball_held = false  # a jelly pad would bounce the ball forever: land on feet
	if mode == "charge":
		if from_center >= edge - 1.2 and action_age == 0: action_age = 1
		if action_age > 0:
			action_age += 1
			f.b_pressed = action_age == 3
			f.b_held = action_age >= 3 and action_age < 35
			f.b_released = action_age == 35
			if action_age > 35 and player.is_on_floor(): f.ball_held = false
			if action_age > 35 and not player.is_on_floor():
				var hv := Vector2(player.velocity.x, player.velocity.z)
				var fall := maxf(0.0, player.global_position.y - (pos.y + 0.85))
				var g := Rules.gravity_up * float(Rules.physics.marble.charge_glide.gravity_scale)
				var t_land := sqrt(2.0 * fall / maxf(g, 0.01))
				if hv.length() * t_land > distance: f.move = -hv.normalized()  # would overfly the lower pad: brake
		return f
	if mode == "swing":
		f.select_tool = "pins"
		if jumped and not player.is_on_floor() and (from_center < Vector2(pos.x - source.x, pos.z - source.z).length() / 2.0 + 3.5 or player.global_position.y < pos.y + 0.9):
			action_age += 1
			f.checker_pressed = action_age == 8
			f.checker_held = action_age >= 8
			airborne = true
		if player.latched: used_swing = true
	var jump_at := edge - 1.0
	if pos.y > source.y + 0.15:
		var target_radius: float = float(target.get("width", 6.0)) / 2.0
		jump_at = minf(jump_at, Vector2(pos.x - source.x, pos.z - source.z).length() - target_radius - 0.8)
	if jumped and player.is_on_floor() and age - jump_tick > 24 and mode != "swing":
		jumped = false  # the hop never left the ground (or landed short): try again
	if not jumped and player.is_on_floor() and from_center >= maxf(0.0, jump_at):
		f.jump_pressed = true
		jumped = true
		jump_tick = age
	f.jump_held = jumped and player.velocity.y >= 0.0
	return f
