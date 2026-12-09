class_name Hud
extends CanvasLayer
## On-screen help and status for test levels:
## top-left = current section with ONE short line of what to do (full explanation behind Help),
## top-right = player status, centre = feedback pops (PERFECT x3, CHECK!),
## bottom-left = the buttons that matter right now (form + tool), or the full controls card while Help is open.
## Help = Start / H toggles the full section explanation and the controls card.

const CONTROLS := "CONTROLS (gamepad / keyboard)\nMove: Left stick / WASD    Camera: Right stick / arrows    A / Space: jump\nLB / RB: previous / next character (Knit, Yeo-Yo, Taw)\n\nB / Q: blink (all characters).\n\nKNIT: hold ground RT / Shift. Hold FORWARD to advance at fixed speed; release forward to stop. Left/right steers. Release RT to ravel.\nNEEDLECAST: airborne RT / Shift aims in slow motion; release to throw. 8 m arc limit. Knit unravels in flight, then reconstructs at a surface hit.\n\nYEO-YO: X / E swings forward on a string, bashes and swings back. RT hooks; A jumps off while keeping momentum. Press RT again to transfer to the next hook. Release keeps the current hook.\nHold ground RT / Shift for a slow, wobbling roll. Fresh air RT hooks. Hold A / Space to hover on your side.\n\nTAW: always a marble. RT / Shift charges on the ground too; release to launch. A jumps and cancels a ground charge.\nAirborne RT aims in slow motion; release to launch. B never charges.\nAim: Left stick / WASD heading; Right stick up/down / arrows elevation. A on landing = timed combo jump.\n\nBack / Backspace retries. Start / H toggles help. F2 opens the character and level menu."

const C_PANEL := Color(0.08, 0.07, 0.12, 0.72)

var help_open: bool = false

var _title: Label
var _hint: Label
var _more: Label
var _hint_short: String = ""
var _hint_full: String = ""
var _status: Label
var _flash: Label
var _flash_tw: Tween
var _prompt_panel: PanelContainer
var _prompt: Label
var _controls_panel: PanelContainer
var _checker_panel: PanelContainer
var _checker_count: Label
var _checker_cap: Label
var _wheel: Control
var _wheel_labels: Array = []
var _menu: PanelContainer
var _menu_label: Label


func _ready() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# set_anchors_preset() in GDScript defaults keep_offsets=false, which keeps the
	# old (0,0) rect and collapses the root to zero size - pushing every anchored
	# child off-screen. Reset the offsets too so the root fills the viewport.
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(C_PANEL))
	root.add_child(panel)
	panel.position = Vector2(16, 16)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_title = _label(24, Color(1.0, 0.85, 0.35))
	vb.add_child(_title)
	_hint = _label(18, Color(0.95, 0.95, 1.0))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(560, 0)
	vb.add_child(_hint)
	_more = _label(14, Color(0.75, 0.75, 0.85))
	_more.text = "More: Start / H"
	vb.add_child(_more)

	_status = _label(16, Color.WHITE)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_status)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.offset_left = -460
	_status.offset_right = -16
	_status.offset_top = 16
	_status.offset_bottom = 16
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	_flash = _label(44, Color.WHITE)
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_flash)
	_flash.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flash.offset_left = -500
	_flash.offset_right = 500
	_flash.offset_top = 170
	_flash.offset_bottom = 230
	_flash.modulate.a = 0.0

	# bottom-left: the buttons that matter right now
	_prompt = _label(18, Color(0.95, 0.95, 1.0))
	_prompt_panel = _bottom_left_panel(root, _prompt, Color(0.08, 0.07, 0.12, 0.6))

	# the full controls card (Help)
	var controls := _label(15, Color(0.9, 0.9, 0.95))
	controls.text = CONTROLS
	_controls_panel = _bottom_left_panel(root, controls, Color(0.08, 0.07, 0.12, 0.85))
	_controls_panel.visible = false

	_checker_panel = PanelContainer.new()
	var disc := _box(Color(0.86, 0.12, 0.18, 0.92))
	disc.set_corner_radius_all(70)
	disc.border_color = Color(1, 1, 1, 0.9)
	disc.set_border_width_all(5)
	_checker_panel.add_theme_stylebox_override("panel", disc)
	_checker_panel.custom_minimum_size = Vector2(140, 140)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	_checker_panel.add_child(cv)
	_checker_cap = _label(16, Color(1, 1, 1, 0.9))
	_checker_cap.text = "BUTTONS"
	_checker_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_checker_cap)
	_checker_count = _label(56, Color.WHITE)
	_checker_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_checker_count)
	root.add_child(_checker_panel)
	_checker_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_checker_panel.offset_left = -170
	_checker_panel.offset_top = -170
	_checker_panel.offset_right = -24
	_checker_panel.offset_bottom = -24
	_checker_panel.visible = false

	# the tool wheel (hold R): five tools in a ring, the pointed-at one highlighted
	_wheel = Control.new()
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_wheel)
	_wheel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for i in 5:
		var ang := TAU * float(i) / 5.0
		var pl := PanelContainer.new()
		pl.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.12, 0.8)))
		var l := _label(20, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.add_child(l)
		_wheel.add_child(pl)
		pl.custom_minimum_size = Vector2(170, 0)
		pl.position = Vector2(sin(ang) * 190.0 - 85.0, -cos(ang) * 190.0 - 20.0)
		_wheel_labels.append(l)
	_wheel.visible = false

	# the opening choice (centre)
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.12, 0.9)))
	_menu_label = _label(30, Color.WHITE)
	_menu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_menu_label)
	root.add_child(_menu)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.visible = false
	_apply_help()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("help") and not event.is_echo():
		help_open = not help_open
		_apply_help()


## Big checker counter (bottom-right): how many checkers you're carrying.
func set_checkers(text: String, show_it: bool, caption: String = "BUTTONS") -> void:
	_checker_panel.visible = show_it
	_checker_count.text = text
	_checker_count.add_theme_font_size_override("font_size", 56 if text.length() <= 3 else 24)
	_checker_cap.text = caption


const WHEEL_NAMES := ["Pins", "Spare buttons", "Sticky tape", "Scissors", "Paint brush"]


func set_wheel(open: bool, pick: int, unlocked: Array, current: int) -> void:
	_wheel.visible = open
	if not open:
		return
	for i in _wheel_labels.size():
		var l: Label = _wheel_labels[i]
		l.text = WHEEL_NAMES[i] + ("" if unlocked[i] else " (locked)") + ("  *" if i == current else "")
		var c := Color(1.0, 0.85, 0.3) if i == pick else (Color.WHITE if unlocked[i] else Color(0.55, 0.55, 0.6))
		l.add_theme_color_override("font_color", c)
		l.add_theme_font_size_override("font_size", 26 if i == pick else 20)


## Section title + hint. Only the hint's FIRST line shows; the rest waits behind Help (Start / H).
func set_section(title: String, hint: String) -> void:
	_title.text = title
	_hint_full = hint
	_hint_short = hint.get_slice("\n", 0)
	_apply_help()


func set_status(text: String) -> void:
	_status.text = text


## The context prompt (bottom-left): the buttons for the current form and tool.
func set_prompt(text: String) -> void:
	# Shared controls follow the character even when a legacy level supplies an old prompt.
	for node in get_tree().get_nodes_in_group("player"):
		if node is Player and not node.is_queued_for_deletion() and node.character in ["knit", "yeoyo", "taw"]:
			text = prompt_for(node)
			break
	if _prompt.text != text:
		_prompt.text = text
		_apply_help()


## A centred choice box (the opening menu); empty text hides it.
func show_menu(text: String) -> void:
	_menu_label.text = text
	_menu.visible = text != ""


func flash(text: String, color: Color = Color.WHITE) -> void:
	_flash.text = text
	_flash.add_theme_color_override("font_color", color)
	_flash.modulate.a = 1.0
	if _flash_tw != null:
		_flash_tw.kill()
	_flash_tw = create_tween()
	_flash_tw.tween_interval(0.6)
	_flash_tw.tween_property(_flash, "modulate:a", 0.0, 0.5)


## The buttons that matter for this player right now: on foot vs as the ball, the selected tool, swinging.
static func prompt_for(p: Player) -> String:
	if p.character == "knit":
		if p.knit_moves != null and p.knit_moves.state == 7:
			return "NEEDLECAST ATTACHED   Recreating Knit at the needle   B / Q: blink"
		if p.knit_moves != null and p.knit_moves.state == 2:
			return "NEEDLECAST   Yarn-ball flight: Knit unravels until a surface hit; then pauses to reform"
		if p.knit_moves != null and p.knit_moves.state in [3, 4, 6]:
			return "UNRAVELLING   Yarn %.1f m   Release RT: ravel   B / Q: blink\nThe large yarn ball stays at the start, spinning and shrinking. Hold FORWARD to move; release forward to stop; release where the bear fits." % maxf(0, p.knit_moves.yarn_left)
		if p.pin_aiming:
			return "NEEDLECAST   Right stick / arrows: aim the reticle (8 m arc)   RELEASE RT / Shift: throw   B / Q: blink"
		return "KNIT   A / Space: jump + double   B / Q: blink\nGround RT: FORWARD moves the needle; release forward to stop; release to ravel. Air RT: hold Needlecast aim; release to throw. 8 m arc limit; surface hits attach."
	if p.character == "yeoyo":
		if p.yeoyo_moves != null and p.yeoyo_moves.bashing:
			return "BASH   Tethered strike: swing forward, hit, and return on the same string"
		if p.yeoyo_moves != null and p.yeoyo_moves.hooked:
			return "SWING   Stick / WASD: build momentum and steer sideways   A / Space: jump off\nRT / Shift: transfer to next hook   B / Q: blink"
		if p.yeoyo_moves != null and p.yeoyo_moves.sleeping:
			return "HOVER   Hold A / Space: spin and descend slowly   Release A: fall normally   B / Q: blink"
		return "YEO-YO   RT / Shift: hook; press again for next hook   A / Space: jump off   B / Q: blink\nX / E: forward bash   Ground RT: hold to roll   A / Space: jump; hold while falling to hover on your side"
	if p.character == "taw":
		if p.charging:
			return "TAW   Hold RT / Shift to aim; RELEASE to launch   A never fires the dash\nStick / WASD: direction   Right stick up/down / arrows: angle"
		return "TAW   Ground or air RT / Shift: hold to charge; release to launch   A / Space: jump\nTime A on landing for a rebound combo. B / Q: blink."
	var lines: Array[String] = []
	if p.latched:
		lines.append("Let go of X / E to fling")
	elif p.form == Player.Form.FOOT:
		lines.append("A / Space jump (again in the air: double)    B / Q blink    RT / Shift curl into the ball")
		var use := ""
		match p.tool:
			"pins":
				use = "pull your pin back" if p.pin_out else ("stop aiming    RT / Shift FIRE" if p.pin_aiming else "aim your pin")
			"buttons":
				use = "drop a button (air) / toss one (ground)"
			"tape":
				use = "lay sticky tape from your feet"
			"scissors":
				use = "cut along a dotted line"
			"paint":
				use = "paint a felt pad into jelly"
		lines.append("X / E %s    Hold R: tool wheel (%s)" % [use, Player.TOOL_NAMES.get(p.tool, p.tool)])
	else:
		var x := "    Hold X / E near a pin: swing" if p.can("swing") else "    (X / E charges too)"
		lines.append("A / Space jump / PERFECT    Ground B / Q: charge    AIR RT / Shift: hold charge, release launch" + x)
		lines.append("Air aim: move stick / WASD = heading; right stick up-down / arrows = elevation. Ball stays curled until impact after release.")
	lines.append("Help: Start / H")
	return "\n".join(lines)


func _apply_help() -> void:
	if _hint == null:
		return
	_hint.text = _hint_full if help_open else _hint_short
	_more.visible = not help_open and _hint_full.contains("\n")
	(_controls_panel.get_child(0) as Label).text = CONTROLS
	_controls_panel.visible = help_open
	_prompt_panel.visible = not help_open and _prompt.text != ""


func _bottom_left_panel(root: Control, content: Control, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(color))
	p.add_child(content)
	root.add_child(p)
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.offset_left = 16
	p.offset_right = 16
	p.offset_top = -16
	p.offset_bottom = -16
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return p


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _box(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s
