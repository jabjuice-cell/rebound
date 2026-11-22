class_name HumanInputSource
extends InputSource
## Reads the real gamepad / keyboard through the actions registered by InputSetup.


func sample() -> InputFrame:
	var f := InputFrame.new()
	f.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	f.jump_pressed = Input.is_action_just_pressed("jump")
	f.jump_held = Input.is_action_pressed("jump")
	f.jump_released = Input.is_action_just_released("jump")
	f.curl_held = Input.is_action_pressed("curl")
	f.slam_pressed = Input.is_action_just_pressed("slam")
	f.slam_held = Input.is_action_pressed("slam")
	f.checker_pressed = Input.is_action_just_pressed("checker")
	f.blink_pressed = Input.is_action_just_pressed("blink")
	f.air_charge_pressed = Input.is_action_just_pressed("air_charge")
	f.air_charge_held = Input.is_action_pressed("air_charge")
	f.restart = Input.is_action_just_pressed("restart")
	return f
