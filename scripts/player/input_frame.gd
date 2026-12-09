class_name InputFrame
extends RefCounted
## Everything the player controller reads in one physics tick.
## Humans and the playtester both produce these, so the controller can't tell them apart.

var character_cycle: int = 0  # LB previous / RB next among Knit, Yeo-Yo and Taw
var move: Vector2 = Vector2.ZERO  # stick: x = right, y = back (forward is -y)
var jump_pressed: bool = false  # A
var jump_held: bool = false
var jump_released: bool = false
var curl_held: bool = false  # RT or LT
var curl_toggle_pressed: bool = false  # Tab: keyboard-only roll toggle
var aim_look := Vector2.ZERO  # right stick / arrows: full sphere Knit spear aim
var charge_pitch: float = 0.0  # air charge: right stick vertical / arrows, positive = aim up
var b_pressed: bool = false  # B: shared blink in all character forms
var b_held: bool = false
var b_released: bool = false
var checker_pressed: bool = false  # X: Pawn = use the selected tool (or hang from an overhead pin), Marble = charge (like B)
var checker_held: bool = false
var checker_released: bool = false
var y_pressed: bool = false  # Y: interact (tape dispensers)
var color_pressed: bool = false  # D-pad up: Knit changes its yarn colour
var y_held: bool = false
var y_released: bool = false
var wheel_held: bool = false  # R: keyboard-only tool wheel, point the stick, let go to pick
var tool_cycle: int = 0  # D-pad left / right: previous / next tool
var tool_direct: String = ""  # keyboard 1-4 / D-pad: pick a tool directly
var select_tool: String = ""  # scripted tests: pick a tool by name
var restart: bool = false
var fire_pressed: bool = false  # RT press; Knit now fires the spear on curl release
var aim_at: Vector3 = Vector3.INF  # scripts and the playtester only: the point they aim a pin at (people aim with the camera)
