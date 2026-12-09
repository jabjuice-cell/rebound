class_name ScriptedInputSource
extends InputSource
## Plays back a timed list of inputs, one tick at a time.
## Each step is {"from": tick, "to": tick, "input": name, "value": Vector2 (move only)}.
## Held inputs are held for from..to-1, "pressed" fires on `from`, "released" on `to`.

var steps: Array = []
var tick: int = 0


func _init(p_steps: Array = []) -> void:
	steps = p_steps


func sample() -> InputFrame:
	var f := InputFrame.new()
	for s in steps:
		var a: int = s["from"]
		var b: int = s["to"]
		if tick < a or tick > b:
			continue
		var held := tick < b
		match String(s["input"]):
			"move":
				if held:
					f.move = s["value"]
			"look":
				if held: f.aim_look = s["value"]
			"pitch":
				if held: f.charge_pitch = float(s["value"])
			"jump":
				f.jump_pressed = f.jump_pressed or tick == a
				f.jump_held = f.jump_held or held
				f.jump_released = f.jump_released or tick == b
			"character_next":
				if tick == a: f.character_cycle += 1
			"character_previous":
				if tick == a: f.character_cycle -= 1
			"curl_toggle":
				f.curl_toggle_pressed = f.curl_toggle_pressed or tick == a
			"curl":
				f.curl_held = f.curl_held or held
			"b", "blink", "charge":
				f.b_pressed = f.b_pressed or tick == a
				f.b_held = f.b_held or held
				f.b_released = f.b_released or tick == b
			"fire":  # X to aim (at the point in "value"), then RT 4 ticks later
				f.checker_pressed = f.checker_pressed or tick == a
				f.checker_held = f.checker_held or tick == a
				f.checker_released = f.checker_released or tick == a + 1
				f.fire_pressed = f.fire_pressed or tick == a + 4
				f.aim_at = s["value"]
			"rt":
				f.fire_pressed = f.fire_pressed or tick == a
			"checker", "x":
				f.checker_pressed = f.checker_pressed or tick == a
				f.checker_held = f.checker_held or held
				f.checker_released = f.checker_released or tick == b
			"select":
				if tick == a:
					f.select_tool = String(s["value"])
			"wheel":
				f.wheel_held = f.wheel_held or held
			"color":
				f.color_pressed = f.color_pressed or tick == a
			"y", "latch", "interact":
				f.y_pressed = f.y_pressed or tick == a
				f.y_held = f.y_held or held
				f.y_released = f.y_released or tick == b
			"restart":
				f.restart = f.restart or tick == a
	tick += 1
	return f
