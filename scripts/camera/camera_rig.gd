class_name CameraRig
extends Node3D
## Follow/orbit camera. Free orbit by default (right stick / arrow keys).
## Camera zones (precision sections) take over with a fixed angle and switch Air Charge aiming to the screen plane.

var target: Player
var cam: Camera3D
var yaw: float = 0.0
var pitch: float = -0.32
var distance: float = 7.5
var zones: Array = []
var _shake: float = 0.0
var _focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	top_level = true
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 500.0
	add_child(cam)
	cam.make_current()


func snap_to_target() -> void:
	if target != null:
		_focus = target.global_position + Vector3(0, 0.9, 0)


func enter_zone(zone: Node) -> void:
	if not zone in zones:
		zones.append(zone)


func exit_zone(zone: Node) -> void:
	zones.erase(zone)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var zone: Node = zones.back() if not zones.is_empty() else null
	var want_dist := 7.5
	if zone == null:
		var inp := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
		yaw -= inp.x * 2.6 * delta
		pitch = clampf(pitch - inp.y * 1.8 * delta, -1.1, 0.35)
	else:
		var k := 1.0 - exp(-5.0 * delta)
		yaw = lerp_angle(yaw, zone.get("yaw"), k)
		pitch = lerpf(pitch, zone.get("pitch"), k)
		want_dist = zone.get("distance")
	distance = lerpf(distance, want_dist, 1.0 - exp(-4.0 * delta))

	var goal := target.global_position + Vector3(0, 0.9, 0)
	_focus = _focus.lerp(goal, 1.0 - exp(-12.0 * delta))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var desired := _focus + b * Vector3(0, 0, distance)

	# keep the camera out of solid walls (thin bars are ignored)
	var ex: Array[RID] = [target.get_rid()]
	var q := PhysicsRayQueryParameters3D.create(_focus, desired, 1, ex)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		desired = hp + (_focus - desired).normalized() * 0.3

	_shake = maxf(_shake, target.shake_request)
	target.shake_request = 0.0
	var off := Vector3.ZERO
	if _shake > 0.0:
		off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.25
		_shake = maxf(_shake - delta, 0.0)
	if target.fov_kick > 0.0:  # blink punch: widen the view for a moment
		cam.fov = 62.0 + target.fov_kick
		target.fov_kick = 0.0
	cam.fov = lerpf(cam.fov, 62.0, 1.0 - exp(-10.0 * delta))
	cam.global_position = desired + off
	if cam.global_position.distance_to(_focus) > 0.05:
		cam.look_at(_focus + off, Vector3.UP)
	target.camera_basis = cam.global_transform.basis
	target.aim_screen_plane = zone != null and bool(zone.get("screen_aim"))
