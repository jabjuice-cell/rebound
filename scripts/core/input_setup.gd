extends Node
## Autoload "InputSetup": registers the game's input actions in code (gamepad first, keyboard fallback).
## Layout matches design/01-moveset.md.


func _ready() -> void:
	_axis("kart_go", JOY_AXIS_TRIGGER_RIGHT, 1.0, [KEY_W], 0.1)
	_axis("kart_brake", JOY_AXIS_TRIGGER_LEFT, 1.0, [KEY_S], 0.1)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0, [KEY_A], 0.2)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0, [KEY_D], 0.2)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0, [KEY_W], 0.2)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0, [KEY_S], 0.2)
	_axis("cam_left", JOY_AXIS_RIGHT_X, -1.0, [KEY_LEFT], 0.2)
	_axis("cam_right", JOY_AXIS_RIGHT_X, 1.0, [KEY_RIGHT], 0.2)
	_axis("cam_up", JOY_AXIS_RIGHT_Y, -1.0, [KEY_UP], 0.2)
	_axis("cam_down", JOY_AXIS_RIGHT_Y, 1.0, [KEY_DOWN], 0.2)
	_axis("curl", JOY_AXIS_TRIGGER_RIGHT, 1.0, [KEY_SHIFT], 0.4)
	_axis("curl", JOY_AXIS_TRIGGER_LEFT, 1.0, [KEY_CTRL], 0.4)  # LT curls too
	_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0, [KEY_SHIFT], 0.4)  # RT only: fires the pin while aiming
	_button("jump", JOY_BUTTON_A, [KEY_SPACE])
	_button("checker", JOY_BUTTON_X, [KEY_E])  # Pawn: use the selected tool / hang from a pin. Marble: latch the yarn
	_button("b_action", JOY_BUTTON_B, [KEY_Q])  # Pawn: blink (the snap), always. Marble: charge
	_button("curl_toggle", JOY_BUTTON_RIGHT_SHOULDER, [KEY_TAB])  # RB: toggle the ball instead of holding RT
	_button("interact", JOY_BUTTON_Y, [KEY_F])  # tape dispensers
	_button("yarn_color", JOY_BUTTON_INVALID, [KEY_C])  # Knit: change yarn colour (keyboard)
	_button("tool_up", JOY_BUTTON_DPAD_UP, [])  # pins
	_button("tool_right", JOY_BUTTON_DPAD_RIGHT, [])  # spare buttons
	_button("tool_down", JOY_BUTTON_DPAD_DOWN, [])  # scissors
	_button("tool_left", JOY_BUTTON_DPAD_LEFT, [])  # tape
	var digits := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]  # pins, buttons, scissors, tape, paint
	for i in 5:
		_button("tool_%d" % (i + 1), JOY_BUTTON_INVALID, [digits[i]])
	_button("tool_wheel", JOY_BUTTON_LEFT_SHOULDER, [KEY_R])  # hold LB: the tool wheel, point the stick
	_button("restart", JOY_BUTTON_BACK, [KEY_BACKSPACE])
	_button("help", JOY_BUTTON_START, [KEY_H, KEY_F1])  # full section explanation + controls card
	_button("ui_accept", JOY_BUTTON_A, [])  # Godot's menu actions have no A / B by default
	_button("ui_cancel", JOY_BUTTON_B, [])


func _ensure(action: String, deadzone: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, deadzone)


func _keys(action: String, keys: Array) -> void:
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _axis(action: String, axis: JoyAxis, dir: float, keys: Array, deadzone: float) -> void:
	_ensure(action, deadzone)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(action, ev)
	_keys(action, keys)


func _button(action: String, button: JoyButton, keys: Array) -> void:
	_ensure(action, 0.5)
	if button != JOY_BUTTON_INVALID:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)
	_keys(action, keys)
