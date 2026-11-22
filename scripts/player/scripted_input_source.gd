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
			"jump":
				f.jump_pressed = f.jump_pressed or tick == a
				f.jump_held = f.jump_held or held
				f.jump_released = f.jump_released or tick == b
			"curl":
				f.curl_held = f.curl_held or held
			"slam":
				f.slam_pressed = f.slam_pressed or tick == a
				f.slam_held = f.slam_held or held
			"ability":
				f.ability_pressed = f.ability_pressed or tick == a
			"swap_next":
				f.swap_next = f.swap_next or tick == a
			"swap_prev":
				f.swap_prev = f.swap_prev or tick == a
			"restart":
				f.restart = f.restart or tick == a
	tick += 1
	return f
