class_name Hud
extends CanvasLayer
## On-screen help and status for test levels:
## top-left = current section and its move explanation, top-right = player status,
## centre = feedback pops (PERFECT x3, CHECK!), bottom-left = full controls card.

const CONTROLS := "CONTROLS   (gamepad  /  keyboard)\n" \
	+ "Move: Left stick / WASD    Camera: Right stick / Arrows    Jump: A / Space (again in the air = double jump)\n" \
	+ "Ball: hold RT or LT (Shift / Ctrl), or toggle with RB / Tab.  As the ball: A = jump, tap on impact = PERFECT, hold B on the ground = charge\n" \
	+ "TOOLS on the D-pad (keys 1-5):  up = pins,  right = snap,  down = spare buttons,  left = tape (press again: scissors)\n" \
	+ "   B / Q uses the tool on foot:  pins = hold to aim, let go to fire;  buttons = drop (air) / toss (ground);  snap = blink;  tape = steer;  scissors = snip\n" \
	+ "YARN: X / E near a pin: ball = spin and fling, on foot = pull it, mid-air = hang.   C = yarn colour.   Y / F = tape dispenser\n" \
	+ "Back / Backspace: restart section     Esc: quit"

var _title: Label
var _hint: Label
var _status: Label
var _flash: Label
var _flash_tw: Tween
var _checker_panel: PanelContainer
var _checker_count: Label
var _checker_cap: Label
var _crosshair: Label
var _wheel: Control
var _wheel_labels: Array = []


func _ready() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.12, 0.72)))
	root.add_child(panel)
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(640, 0)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_title = _label(26, Color(1.0, 0.85, 0.35))
	vb.add_child(_title)
	_hint = _label(17, Color(0.95, 0.95, 1.0))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(620, 0)
	vb.add_child(_hint)

	_status = _label(18, Color.WHITE)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_status)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.offset_left = -460
	_status.offset_right = -16
	_status.offset_top = 16

	_flash = _label(44, Color.WHITE)
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_flash)
	_flash.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flash.offset_left = -500
	_flash.offset_right = 500
	_flash.offset_top = 170
	_flash.modulate.a = 0.0

	var controls := _label(14, Color(0.9, 0.9, 0.95))
	controls.text = CONTROLS
	var cpanel := PanelContainer.new()
	cpanel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.07, 0.12, 0.6)))
	cpanel.add_child(controls)
	root.add_child(cpanel)
	cpanel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	cpanel.offset_left = 16
	cpanel.offset_bottom = -16
	cpanel.offset_top = -180
	cpanel.grow_vertical = Control.GROW_DIRECTION_BEGIN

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

	_crosshair = _label(40, Color.WHITE)
	_crosshair.text = "+"
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_crosshair)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -30
	_crosshair.offset_right = 30
	_crosshair.offset_top = -30
	_crosshair.offset_bottom = 30
	_crosshair.visible = false

	# the tool wheel (hold LB): six tools in a ring, the pointed-at one highlighted
	_wheel = Control.new()
	root.add_child(_wheel)
	_wheel.set_anchors_preset(Control.PRESET_CENTER)
	for i in 6:
		var ang := TAU * float(i) / 6.0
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


## Big checker counter (bottom-right): how many checkers you're carrying.
func set_checkers(text: String, show_it: bool, caption: String = "BUTTONS") -> void:
	_checker_panel.visible = show_it
	_checker_count.text = text
	_checker_cap.text = caption


const WHEEL_NAMES := ["Pins", "Spare buttons", "Snap", "Sticky tape", "Scissors", "Paint (soon)"]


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


func set_crosshair(on: bool, good: bool) -> void:
	_crosshair.visible = on
	_crosshair.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if good else Color(1.0, 0.5, 0.5))


func set_section(title: String, hint: String) -> void:
	_title.text = title
	_hint.text = hint


func set_status(text: String) -> void:
	_status.text = text


func flash(text: String, color: Color = Color.WHITE) -> void:
	_flash.text = text
	_flash.add_theme_color_override("font_color", color)
	_flash.modulate.a = 1.0
	if _flash_tw != null:
		_flash_tw.kill()
	_flash_tw = create_tween()
	_flash_tw.tween_interval(0.6)
	_flash_tw.tween_property(_flash, "modulate:a", 0.0, 0.5)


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
