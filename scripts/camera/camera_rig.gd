class_name CameraRig
extends Node3D
## Player-owned orbit: movement, tape heading and level zones never steer the view.
## Position follows smoothly; right stick / arrows ease the angular velocity in and out.

var target: Player
var cam: Camera3D
var yaw: float = 0.0
var pitch: float = -0.32
var distance: float = 7.5
var zones: Array = []
var _shake: float = 0.0
var _focus: Vector3 = Vector3.ZERO
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D
var _aim_k: float = 0.0
var _needle_focus: float = 0.0
var _tilt: ShaderMaterial
var _orbit_velocity := Vector2.ZERO
var _obstruction_distance := 7.5
var _initialized := false
var _cross: Control


func _ready() -> void:
	top_level = true
	cam = Camera3D.new()
	cam.fov = 62.0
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
	delta = GameFeel.physics_delta()
	_marker.visible = target.pin_target_ok and target.character != "knit"
	if target.pin_target_ok:
		var n := target.pin_target_normal
		var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
		_marker.global_transform = Transform3D(Basis(x, n, x.cross(n)), target.pin_target + n * 0.03)
	if target.camera_reset_yaw != INF:
		# Only the initial spawn chooses an angle. Retries preserve the player's view.
		if not _initialized:
			yaw = wrapf(target.camera_reset_yaw, -PI, PI)
			_initialized = true
		target.camera_reset_yaw = INF
	var aiming: bool = target.pin_aiming
	_aim_k = lerpf(_aim_k, 1.0 if aiming else 0.0, 1.0 - exp(-12.0 * delta))
	var inp := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if target.charging and not target.charge_on_ground and target.character != "knit":
		inp.y = 0.0  # vertical look input now tilts the character's launch aim
	var sens := lerpf(1.0, 0.6, _aim_k)
	var wanted_velocity := Vector2(-inp.x * 2.6, -inp.y * 1.8) * sens
	_orbit_velocity = _orbit_velocity.lerp(wanted_velocity, 1.0 - exp(-16.0 * delta))
	yaw = wrapf(yaw + _orbit_velocity.x * delta, -PI, PI)
	# Aiming never restores an earlier pitch: the angle stays where you leave it.
	pitch = clampf(pitch + _orbit_velocity.y * delta, -1.35, 1.4)
	var want_dist := lerpf(7.5, 2.5, _aim_k)
	distance = lerpf(distance, want_dist, 1.0 - exp(-10.0 * delta))

	var goal: Vector3 = target.global_position + Vector3(0, 0.9, 0)
	_focus = _focus.lerp(goal, 1.0 - exp(-12.0 * delta))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	_focus = _focus.lerp(goal + b.x * (0.95 + 0.6 * maxf(sin(pitch), 0.0)) * _aim_k + Vector3.UP * 0.3 * _aim_k, _aim_k)  # over the right shoulder
	var desired := _focus + b * Vector3(0, 0, distance)

	# Sweep a small camera volume so corners cannot clip the near plane.
	var ex: Array[RID] = [target.get_rid()]
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, _focus)
	query.motion = desired - _focus
	query.collision_mask = 1
	query.exclude = ex
	var safe := get_world_3d().direct_space_state.cast_motion(query)
	var clear_distance := distance * safe[0]
	# Retract immediately for safety; ease back out when an obstruction clears.
	if clear_distance < _obstruction_distance:
		_obstruction_distance = clear_distance
	else:
		_obstruction_distance = lerpf(_obstruction_distance, clear_distance, 1.0 - exp(-7.0 * delta))
	desired = _focus + b.z * _obstruction_distance

	_shake = maxf(_shake, target.shake_request)
	target.shake_request = 0.0
	var off := Vector3.ZERO
	if _shake > 0.0:
		off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.25
		_shake = maxf(_shake - delta, 0.0)
	if target.fov_kick > 0.0:  # blink punch: widen the view for a moment
		cam.fov = 62.0 + target.fov_kick
		target.fov_kick = 0.0
	cam.fov = lerpf(cam.fov, lerpf(62.0, 55.0, _aim_k), 1.0 - exp(-10.0 * delta))
	_cross.visible = _aim_k > 0.5
	var focus_target := 0.0
	if target.character == "knit" and target.knit_moves != null:
		if target.knit_moves.state == 1: focus_target = 1.0
		elif target.knit_moves.state == 6: focus_target = 0.75
		elif target.knit_moves.state == 2: focus_target = 0.35
	_needle_focus = lerpf(_needle_focus, focus_target, 1 - exp(-12 * delta))
	_tilt.set_shader_parameter("needle_focus", _needle_focus)
	_tilt.set_shader_parameter("amount", 1.0 - 0.85 * _aim_k)  # clear view while aiming
	(_cross as Crosshair).locked = target.pin_target_ok
	cam.global_position = desired + off
	if cam.global_position.distance_to(_focus) > 0.05:
		cam.look_at(_focus + off, Vector3.UP)
	target.aim_camera_position = cam.global_position
	target.camera_basis = cam.global_transform.basis
	var ray_from := cam.global_position
	var ray_to := ray_from - cam.global_basis.z * 100
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ray_from, ray_to, 5, [target.get_rid()]))
	target.reticle_target = hit.position if not hit.is_empty() else ray_to
	target.aim_screen_plane = false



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
