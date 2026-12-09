class_name DebugMenu
extends CanvasLayer
## Debug menu: switch character or level at any time. F2, or click both sticks together.
## The game is paused while it is open. Debug builds only.

const TITLE_COLOR := Color(1.0, 0.85, 0.35)

var level: BoardBase
var _buttons: Dictionary = {}  # "char:knit" / "level:1" -> Button
var _closing: bool = false


func _init(owner_level: BoardBase) -> void:
	level = owner_level


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.07, 0.12)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", box)
	centre.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	panel.add_child(rows)
	_text(rows, "DEBUG MENU", 32, TITLE_COLOR)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	rows.add_child(columns)
	var chars := _column(columns, "Character")
	for id: String in Player.CHARACTER_NAMES:
		_button(chars, "char:" + id, Player.CHARACTER_NAMES[id], _pick_character.bind(id))
	var level_scroll := ScrollContainer.new()
	level_scroll.follow_focus = true
	level_scroll.custom_minimum_size = Vector2(400, 650)
	columns.add_child(level_scroll)
	var levels := _column(level_scroll, "Level")
	var level_numbers := BoardBase.LEVEL_NAMES.keys()
	level_numbers.sort()
	for n: int in level_numbers:
		_button(levels, "level:%d" % n, BoardBase.LEVEL_NAMES[n], _pick_level.bind(n))
	_text(rows, "Choose: A / Enter     Close: B / Esc / F2", 18, Color(0.85, 0.85, 0.95))


func _input(event: InputEvent) -> void:
	if _is_toggle(event):
		get_viewport().set_input_as_handled()
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action("ui_cancel"):  # close on release, so the game never sees the press
		get_viewport().set_input_as_handled()
		if event.is_action_released("ui_cancel"):
			close()


func _is_toggle(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_F2
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_STICK:
			return Input.is_joy_button_pressed(event.device, JOY_BUTTON_RIGHT_STICK)
		if event.button_index == JOY_BUTTON_RIGHT_STICK:
			return Input.is_joy_button_pressed(event.device, JOY_BUTTON_LEFT_STICK)
	return false


func open() -> void:
	if _closing:
		return
	GameFeel.set_menu_paused(true)
	visible = true
	for id: String in Player.CHARACTER_NAMES:
		_mark("char:" + id, id == level.player.character)
	for n: int in BoardBase.LEVEL_NAMES:
		_mark("level:%d" % n, n == level.level_id())
	_buttons["char:" + level.player.character].grab_focus()


## The game resumes a moment later, so the button that closed the menu doesn't also make the player act.
func close() -> void:
	if not visible or _closing:
		return
	visible = false
	_closing = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_closing = false
	GameFeel.set_menu_paused(false)


func _pick_character(id: String) -> void:
	level.player.set_character(id)
	close()


func _pick_level(n: int) -> void:
	if _closing:
		return
	visible = false
	_closing = true
	GameFeel.set_menu_paused(false)
	BoardBase.carried_character = level.player.character
	if n == 0:
		level.load_move_lab()
	else:
		level.load_board(n)


func _mark(key: String, on: bool) -> void:
	var btn: Button = _buttons[key]
	btn.text = str(btn.get_meta("label")) + ("  (now)" if on else "")


func _column(parent: Control, title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)
	_text(col, title, 22, Color.WHITE)
	return col


func _text(parent: Control, text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)


func _button(parent: Control, key: String, label: String, action: Callable) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(340, 48)
	btn.add_theme_font_size_override("font_size", 22)
	btn.set_meta("label", label)
	btn.text = label
	btn.pressed.connect(action)
	parent.add_child(btn)
	_buttons[key] = btn


# ---------------------------------------------------------------- --autotest-debug

static var _test_step: int = 0  # survives the level changes the test makes


## Drives the menu with real key events: pick Yeo-Yo, go to Board 1, come back to the Move Lab.
func autotest() -> void:
	await _frames(20)
	var p := level.player
	match _test_step:
		0:
			await _key(KEY_F2)
			level.check(visible and get_tree().paused, "F2 opens the menu and pauses the game")
			await _key(KEY_ESCAPE)
			level.check(not visible and not get_tree().paused, "Esc closes it and the game carries on")
			await _key(KEY_F2)
			_buttons["char:yeoyo"].grab_focus()
			await _key(KEY_ENTER)
			level.check(p.character == "yeoyo" and not get_tree().paused, "picking Yeo-Yo switches character")
			await _pad([JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK])
			level.check(visible, "gamepad: both sticks open the menu")
			await _pad([JOY_BUTTON_B])
			level.check(not visible and not get_tree().paused, "gamepad: B closes it")
			await _pad([JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK])
			await _pad([JOY_BUTTON_DPAD_UP])
			await _pad([JOY_BUTTON_A])
			level.check(p.character == "knit" and not get_tree().paused, "gamepad: D-pad and A pick Knit")
			p.set_character("yeoyo")
			await _go("level:1")
		1:
			level.check(level.level_id() == 1, "picking Board 1 loads it")
			level.check(level.player.character == "yeoyo" and not get_tree().paused, "still Yeo-Yo, not paused")
			await _go("level:0")
		2:
			level.check(level.level_id() == 0, "picking the Move Lab loads it")
			level.check(p.character == "yeoyo" and p.is_physics_processing(), "still Yeo-Yo, straight into play (no opening menu)")
			level.autotest_done()


func _go(key: String) -> void:
	if not level._check_fails.is_empty():
		level.autotest_done()
		return
	_test_step += 1
	await _key(KEY_F2)
	_buttons[key].grab_focus()
	_key(KEY_ENTER)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(4)


func _pad(buttons: Array) -> void:
	for down: bool in [true, false]:
		for button: JoyButton in buttons:
			var ev := InputEventJoypadButton.new()
			ev.button_index = button
			ev.pressed = down
			Input.parse_input_event(ev)
			await _frames(4)


func _frames(n: int) -> void:
	for i in n:
		if is_inside_tree():  # a level change takes this menu away mid-test
			await get_tree().process_frame
	for i in n:
		if is_inside_tree():
			await get_tree().physics_frame
