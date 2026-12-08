class_name InputFrame
extends RefCounted
## Everything the player controller reads in one physics tick.
## Humans and the playtester both produce these, so the controller can't tell them apart.

var move: Vector2 = Vector2.ZERO  # stick: x = right, y = back (forward is -y)
var jump_pressed: bool = false  # A
var jump_held: bool = false
var jump_released: bool = false
var curl_held: bool = false  # RT or LT
var ball_held: bool = false  # scripts and the playtester: be the Marble (what RB-toggle on does for a player). Knit's RT is the needle, not the ball
var curl_toggle_pressed: bool = false  # RB: switch ball / normal without holding
var b_pressed: bool = false  # B: Pawn = blink (always), Marble = charge (hold)
var b_held: bool = false
var b_released: bool = false
var checker_pressed: bool = false  # X: Pawn = use the selected tool (or hang from an overhead pin), Marble = charge (like B)
var checker_held: bool = false
var checker_released: bool = false
var y_pressed: bool = false  # Y: interact (tape dispensers)
var color_pressed: bool = false  # D-pad up: Knit changes its yarn colour
var y_held: bool = false
var y_released: bool = false
var wheel_held: bool = false  # LB: hold for the tool wheel, point the stick, let go to pick
var tool_cycle: int = 0  # D-pad left / right: previous / next tool
var tool_direct: String = ""  # keyboard 1-4 / D-pad: pick a tool directly
var select_tool: String = ""  # scripted tests: pick a tool by name
var restart: bool = false
var fire_pressed: bool = false  # RT: fires the pin while aiming (RT is also the curl, which waits while you aim)
var spear_at: Vector3 = Vector3.INF  # scripts and the playtester: Knit throws his needle at exactly this point (a lobbed throw, any time he holds it)
var aim_at: Vector3 = Vector3.INF  # scripts and the playtester only: the point they aim a pin at (people aim with the camera)
