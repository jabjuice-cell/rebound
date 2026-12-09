extends Node
## Run: Godot --headless --path . tests/knit_camera_test.tscn
var failures := 0
var checks := 0

func _ready() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("CHECK %s: %s" % ["OK" if ok else "FAIL", label])

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func run() -> void:
	var board := load("res://scenes/levels/board_01_sewing_box.tscn").instantiate() as BoardBase
	add_child(board)
	await frames(5)
	board.set_physics_process(false)
	var p := board.player
	var rig := board.rig
	p.set_physics_process(false)
	rig.yaw = 0.7
	rig.pitch = -0.4
	var zone := Node3D.new()
	board.add_child(zone)
	rig.enter_zone(zone)
	for i in 60:
		p.position.z -= 0.05
		await frames(1)
	verify(is_equal_approx(rig.yaw, 0.7) and is_equal_approx(rig.pitch, -0.4), "advancing and camera zones preserve the chosen angle")
	p.taping = true
	p.tape_heading = Vector3.RIGHT
	await frames(30)
	verify(is_equal_approx(rig.yaw, 0.7), "tape heading cannot steer the camera")
	p.taping = false
	Input.action_press("cam_right")
	await frames(2)
	var first_speed: float = absf(rig._orbit_velocity.x)
	await frames(20)
	verify(absf(rig._orbit_velocity.x) > first_speed and rig.yaw < 0.7, "camera input accelerates smoothly")
	Input.action_release("cam_right")
	await frames(90)
	verify(rig._orbit_velocity.length() < 0.001, "camera eases to rest after release")
	p.pin_aiming = true
	rig.pitch = -1.2
	await frames(30)
	p.pin_aiming = false
	await frames(90)
	verify(is_equal_approx(rig.pitch, -1.2), "leaving aim preserves player pitch")
	var before_yaw: float = rig.yaw
	board._respawn()
	await frames(5)
	verify(is_equal_approx(rig.yaw, before_yaw) and is_equal_approx(rig.pitch, -1.2), "respawn preserves yaw and pitch")
	# An actual wall behind the player must retract the camera volume.
	rig.yaw = 0
	rig.pitch = 0
	rig.snap_to_target()
	await frames(90)
	var wall := board.b.box(rig._focus + Vector3(0, 0, 3), Vector3(6, 6, 0.5), Color.WHITE)
	await frames(5)
	verify(rig._obstruction_distance < 2.6, "camera volume stops before a solid wall")
	var blocked: float = rig._obstruction_distance
	wall.queue_free()
	await frames(2)
	verify(rig._obstruction_distance < 7.0, "camera extension eases after a wall clears")
	await frames(100)
	verify(rig._obstruction_distance > blocked + 3.0, "camera returns to normal distance")
	print("CAMERA TEST checks=%d failed=%d" % [checks, failures])
	board.queue_free()
	await frames(2)
	get_tree().quit(1 if failures else 0)
