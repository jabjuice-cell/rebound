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
	f.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	f.jump_pressed = Input.is_action_just_pressed("jump")
	f.jump_held = Input.is_action_pressed("jump")
	f.jump_released = Input.is_action_just_released("jump")
	f.curl_held = Input.is_action_pressed("curl")
	f.curl_toggle_pressed = Input.is_action_just_pressed("curl_toggle")
	f.b_pressed = Input.is_action_just_pressed("b_action")
	f.b_held = Input.is_action_pressed("b_action")
	f.b_released = Input.is_action_just_released("b_action")
	f.checker_pressed = Input.is_action_just_pressed("checker")
	f.checker_held = Input.is_action_pressed("checker")
	f.checker_released = Input.is_action_just_released("checker")
	f.y_pressed = Input.is_action_just_pressed("interact")
	f.y_held = Input.is_action_pressed("interact")
	f.y_released = Input.is_action_just_released("interact")
	f.color_pressed = Input.is_action_just_pressed("yarn_color")
	if Input.is_action_just_pressed("tool_up"):
		f.tool_direct = "pins"
	elif Input.is_action_just_pressed("tool_right"):
		f.tool_direct = "buttons"
	elif Input.is_action_just_pressed("tool_down"):
		f.tool_direct = "scissors"
	elif Input.is_action_just_pressed("tool_left"):
		f.tool_direct = "tape"
	var keys := ["pins", "buttons", "scissors", "tape", "paint"]
	for i in keys.size():
		if Input.is_action_just_pressed("tool_%d" % (i + 1)):
			f.tool_direct = keys[i]
	f.wheel_held = Input.is_action_pressed("tool_wheel")  # LB / R: the same field the scripted tool-wheel test drives
	f.fire_pressed = Input.is_action_just_pressed("fire")
	f.restart = Input.is_action_just_pressed("restart")
	return f
