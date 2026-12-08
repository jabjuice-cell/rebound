class_name CameraRig
extends Node3D
## Follow/orbit camera. Free orbit by default (right stick / arrow keys).
## Camera zones (precision sections) take over with a fixed angle and switch Air Charge aiming to the screen plane.

var target: Player
var cam: Camera3D
var yaw: float = 0.0
var pitch: float = -0.32
var distance: float = float(LookKit.cfg().camera.distance)
var zones: Array = []
var _shake: float = 0.0
var _focus: Vector3 = Vector3.ZERO
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D
var _aim_k: float = 0.0
var _tilt: ShaderMaterial
var _was_aiming := false
var _pre_pitch := 0.0  # the height of the view before aiming: it settles back there afterwards
var _settle := 0.0
var _cross: Control


func _ready() -> void:
	top_level = true
	cam = Camera3D.new()
	cam.fov = float(LookKit.cfg().camera.fov)
	cam.far = 500.0
	add_child(cam)
	cam.make_current()
	# where the pin will stick: a green ring, only while aiming at something it sticks in
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.12
	tm.outer_radius = 0.18
	_marker.mesh = tm
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.albedo_color = Color(0.3, 1.0, 0.4)
	_marker_mat.no_depth_test = true
	_marker.material_override = _marker_mat
	add_child(_marker)
	_marker.top_level = true
	_marker.visible = false
	if not bool(LookKit.cfg().camera.tilt_shift):  # off by default: it hid distance (look.json "camera.tilt_shift")
		_build_crosshair()
		return
	var lens := CanvasLayer.new()  # tilt-shift: the top and bottom of the picture go soft, like a photo of a tiny model
	lens.layer = -1
	add_child(lens)
	var glass := ColorRect.new()
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tilt = ShaderMaterial.new()
	_tilt.shader = load("res://shaders/tilt_shift.gdshader")
	glass.material = _tilt
	lens.add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_crosshair()


func _build_crosshair() -> void:
	var layer := CanvasLayer.new()  # the aiming crosshair
	add_child(layer)
	_cross = Crosshair.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross.visible = false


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
	_marker.visible = target.pin_target_ok
	if target.pin_target_ok:
		var n := target.pin_target_normal
		var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
		_marker.global_transform = Transform3D(Basis(x, n, x.cross(n)), target.pin_target + n * 0.03)
	if target.camera_reset_yaw != INF:  # respawned: straight behind Knit, default height
		yaw = wrapf(target.camera_reset_yaw, -PI, PI)
		pitch = -0.32
		_aim_k = 0.0
		target.camera_reset_yaw = INF
		snap_to_target()
	var zone: Node = zones.back() if not zones.is_empty() else null
	if target.taping:  # follow the end of the tape, behind its heading
		var h: Vector3 = target.tape_heading
		yaw = lerp_angle(yaw, atan2(-h.x, -h.z), 1.0 - exp(-4.0 * delta))
		zone = null
	var want_dist := float(LookKit.cfg().camera.distance)
	var aiming: bool = target.pin_aiming
	_aim_k = move_toward(_aim_k, 1.0 if aiming else 0.0, delta * 6.0)
	if aiming:
		zone = null  # aiming always hands the camera to you
	if aiming and not _was_aiming:
		if _settle <= 0.0:
			_pre_pitch = pitch
		_settle = 0.0  # aiming again straight away: the view is yours at once
	elif _was_aiming and not aiming:
		_settle = 0.45
	_was_aiming = aiming
	if _settle > 0.0:
		_settle -= delta
		pitch = lerpf(pitch, _pre_pitch, 1.0 - exp(-12.0 * delta))
	if zone == null:
		var inp := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
		var sens := lerpf(1.0, 0.6, _aim_k)  # finer control while aiming
		yaw -= inp.x * 2.6 * sens * delta
		pitch -= inp.y * 1.8 * sens * delta
		if aiming:
			pitch = clampf(pitch, -1.35, 1.4)  # free aim: nearly straight up and straight down
		elif _settle <= 0.0:
			pitch = clampf(pitch, -1.1, 0.5)
	else:
		var k := 1.0 - exp(-5.0 * delta)
		yaw = lerp_angle(yaw, zone.get("yaw"), k)
		pitch = lerpf(pitch, zone.get("pitch"), k)
		want_dist = zone.get("distance")
	want_dist = lerpf(want_dist, 2.5, _aim_k)  # firing mode: in close
	distance = lerpf(distance, want_dist, 1.0 - exp(-(4.0 + 10.0 * _aim_k) * delta))

	var goal: Vector3 = target.tape_head + Vector3(0, 0.6, 0) if target.taping else target.global_position + Vector3(0, 0.9, 0)
	_focus = _focus.lerp(goal, 1.0 - exp(-12.0 * delta))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	_focus = _focus.lerp(goal + b.x * (0.95 + 0.6 * maxf(sin(pitch), 0.0)) * _aim_k + Vector3.UP * 0.3 * _aim_k, _aim_k)  # over the right shoulder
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
		cam.fov = float(LookKit.cfg().camera.fov) + target.fov_kick
		target.fov_kick = 0.0
	cam.fov = lerpf(cam.fov, lerpf(float(LookKit.cfg().camera.fov), float(LookKit.cfg().camera.aim_fov), _aim_k), 1.0 - exp(-10.0 * delta))
	_cross.visible = _aim_k > 0.5
	if _tilt != null:
		_tilt.set_shader_parameter("amount", 1.0 - 0.85 * _aim_k)  # clear view while aiming
	(_cross as Crosshair).locked = target.pin_target_ok
	cam.global_position = desired + off
	if cam.global_position.distance_to(_focus) > 0.05:
		cam.look_at(_focus + off, Vector3.UP)
	target.camera_basis = cam.global_transform.basis
	target.aim_screen_plane = zone != null and bool(zone.get("screen_aim"))



## A small ring and dot at the screen centre while aiming; green when a cork target is locked.
class Crosshair extends Control:
	var locked := false:
		set(v):
			if v != locked:
				locked = v
				queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.35, 1.0, 0.45) if locked else Color(1, 1, 1, 0.85)
		draw_arc(c, 14.0, 0.0, TAU, 32, Color(0, 0, 0, 0.35), 4.0)
		draw_arc(c, 14.0, 0.0, TAU, 32, col, 2.0)
		draw_circle(c, 2.5, col)
