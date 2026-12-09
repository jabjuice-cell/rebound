class_name HumanInputSource
extends InputSource
## Reads the real gamepad / keyboard through the actions registered by InputSetup.


func _init() -> void:
	if InputMap.has_action("fire"):
		return
	InputMap.add_action("fire", 0.4)  # RT only (LT also curls): fires the pin while aiming
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	InputMap.action_add_event("fire", rt)
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	InputMap.action_add_event("fire", shift)


func sample() -> InputFrame:
	var f := InputFrame.new()
	f.character_cycle = int(GameFeel.was_pressed("character_next")) - int(GameFeel.was_pressed("character_previous"))
	f.aim_look = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	f.charge_pitch = Input.get_axis("cam_down", "cam_up")
	f.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	f.jump_pressed = GameFeel.was_pressed("jump")
	f.jump_held = Input.is_action_pressed("jump")
	f.jump_released = GameFeel.was_released("jump")
	f.curl_held = Input.is_action_pressed("curl")
	f.curl_toggle_pressed = GameFeel.was_pressed("curl_toggle")
	f.b_pressed = GameFeel.was_pressed("b_action")
	f.b_held = Input.is_action_pressed("b_action")
	f.b_released = GameFeel.was_released("b_action")
	f.checker_pressed = GameFeel.was_pressed("checker")
	f.checker_held = Input.is_action_pressed("checker")
	f.checker_released = GameFeel.was_released("checker")
	f.y_pressed = GameFeel.was_pressed("interact")
	f.y_held = Input.is_action_pressed("interact")
	f.y_released = GameFeel.was_released("interact")
	f.color_pressed = GameFeel.was_pressed("yarn_color")
	if GameFeel.was_pressed("tool_up"):
		f.tool_direct = "pins"
	elif GameFeel.was_pressed("tool_right"):
		f.tool_direct = "buttons"
	elif GameFeel.was_pressed("tool_down"):
		f.tool_direct = "scissors"
	elif GameFeel.was_pressed("tool_left"):
		f.tool_direct = "tape"
	var keys := ["pins", "buttons", "scissors", "tape", "paint"]
	for i in keys.size():
		if GameFeel.was_pressed("tool_%d" % (i + 1)):
			f.tool_direct = keys[i]
	f.wheel_held = Input.is_action_pressed("tool_wheel")  # R: the same field the scripted tool-wheel test drives
	f.fire_pressed = GameFeel.was_pressed("fire")
	f.restart = GameFeel.was_pressed("restart")
	return f
