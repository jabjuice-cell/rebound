class_name InputFrame
extends RefCounted
## Everything the player controller reads in one physics tick.
## Humans and the playtester both produce these, so the controller can't tell them apart.

var move: Vector2 = Vector2.ZERO  # stick: x = right, y = back (forward is -y)
var jump_pressed: bool = false
var jump_held: bool = false
var jump_released: bool = false
var curl_held: bool = false
var slam_pressed: bool = false
var slam_held: bool = false
var ability_pressed: bool = false
var swap_prev: bool = false
var swap_next: bool = false
var restart: bool = false
