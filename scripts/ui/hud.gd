class_name Hud
extends CanvasLayer
## On-screen help and status for test levels:
## top-left = current section and its move explanation, top-right = player status,
## centre = feedback pops (PERFECT x3, CHECK!), bottom-left = full controls card.

const CONTROLS := "CONTROLS   (gamepad  /  keyboard)\n" \
	+ "Move: Left stick / WASD        Camera: Right stick / Arrow keys\n" \
	+ "A / Space: Jump.  As Marble: hold on ground = Charge Launch, tap as you hit something = PERFECT rebound\n" \
	+ "RT / Shift (hold): curl into the Marble.  Release in the air = Pop\n" \
	+ "LB / C (hold, Marble in the air): Air Charge, aim with the stick, release to blast\n" \
	+ "LT / Ctrl: Slam (Marble, in the air).  Hold during Air Charge = aim downward\n" \
	+ "B / Q: King's Step (blink)      X / E: drop a Checker\n" \
	+ "Back / Backspace: restart section     Esc: quit"

var _title: Label
var _hint: Label
var _status: Label
var _flash: Label
var _flash_tw: Tween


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
	cpanel.offset_top = -170
	cpanel.grow_vertical = Control.GROW_DIRECTION_BEGIN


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
