extends Node
var failures := 0
func _ready() -> void:
	run.call_deferred()
func verify(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
	print("CHECK %s: %s" % ["OK" if ok else "FAIL", what])
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func run() -> void:
	var board = load("res://scenes/levels/board_02_needle_rush.tscn").instantiate()
	add_child(board)
	board.set_physics_process(false)
	var p: Player = board.player
	p.input_source = ScriptedInputSource.new([
		{"from": 5, "to": 6, "input": "select", "value": "scissors"},
		{"from": 10, "to": 25, "input": "wheel"},
		{"from": 30, "to": 31, "input": "x"},
	])
	await frames(50)
	verify(p.tool == "pins" and not p.wheel_open, "craft selection and wheel cannot interrupt the movement course")
	verify(not p.pin_aiming and not p.pin_out, "an early swing press never opens pin aiming or fires a tool")
	verify(get_tree().get_nodes_in_group("paintable").is_empty() and get_tree().get_nodes_in_group("checker_pickup").is_empty(), "course has no paint or consumable pickups")
	board.enter_section(1)
	verify(board.current == 0, "crossing a checkpoint trigger does not bank it before landing")
	p.die()
	await frames(3)
	verify(board.current == 0 and board._pending_checkpoint == -1 and p.position.z > 0, "a missed landing retries the last earned checkpoint")
	board.queue_free()
	await frames(2)
	print("RUSH CONTROLS failed=%d" % failures)
	get_tree().quit(1 if failures else 0)
