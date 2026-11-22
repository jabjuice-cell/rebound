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
			"checker":
				f.checker_pressed = f.checker_pressed or tick == a
			"blink":
				f.blink_pressed = f.blink_pressed or tick == a
			"air_charge":
				f.air_charge_pressed = f.air_charge_pressed or tick == a
				f.air_charge_held = f.air_charge_held or held
			"restart":
				f.restart = f.restart or tick == a
	tick += 1
	return f
