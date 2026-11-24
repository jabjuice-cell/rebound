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
var aim_pitch: float = 0.0
var _viewmodel: Node3D
var _marker: MeshInstance3D
var _marker_mat: StandardMaterial3D


func _ready() -> void:
	top_level = true
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 500.0
	add_child(cam)
	cam.make_current()
	# first-person viewmodel: Knit's glass mitt holding a pin, point forward
	_viewmodel = Node3D.new()
	cam.add_child(_viewmodel)
	_viewmodel.position = Vector3(0.28, -0.24, -0.55)
	var mitt := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	mitt.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.3, 0.88, 0.92)
	mm.roughness = 0.05
	mm.clearcoat_enabled = true
	mitt.material_override = mm
	_viewmodel.add_child(mitt)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = 0.012
	cm.height = 0.5
	shaft.mesh = cm
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.85, 0.87, 0.9)
	steel.metallic = 1.0
	steel.roughness = 0.15
	shaft.material_override = steel
	_viewmodel.add_child(shaft)
	shaft.rotation.x = PI * 0.5
	shaft.position = Vector3(-0.02, 0.05, -0.25)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.045
	hm.height = 0.09
	head.mesh = hm
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(1.0, 0.35, 0.6)
	pink.roughness = 0.05
	head.material_override = pink
	_viewmodel.add_child(head)
	head.position = Vector3(-0.02, 0.05, 0.0)
	_viewmodel.visible = false
	# where the pin will land: green on soft materials, red on hard ones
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
	if target.aiming:
		_first_person(delta)
		return
	_viewmodel.visible = false
	_marker.visible = false
	var zone: Node = zones.back() if not zones.is_empty() else null
	if target.taping:  # follow the end of the tape, behind its heading
		var h: Vector3 = target.tape_heading
		yaw = lerp_angle(yaw, atan2(-h.x, -h.z), 1.0 - exp(-4.0 * delta))
		zone = null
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

	var goal: Vector3 = target.tape_head + Vector3(0, 0.6, 0) if target.taping else target.global_position + Vector3(0, 0.9, 0)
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


## Knit holding B: look through its eyes, aim the pin with either stick.
func _first_person(delta: float) -> void:
	var look := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back") * 0.7
	yaw -= look.x * 2.2 * delta
	aim_pitch = clampf(aim_pitch - look.y * 1.6 * delta, -1.3, 1.3)
	var head := target.global_position + Vector3.UP * 0.45
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(aim_pitch, yaw, 0.0)), head)
	cam.fov = lerpf(cam.fov, 70.0, 1.0 - exp(-10.0 * delta))
	_viewmodel.visible = true
	_viewmodel.position.y = -0.24 + sin(Time.get_ticks_msec() * 0.003) * 0.005  # a slight hand bob
	target.camera_basis = cam.global_transform.basis
	_focus = head
	var ex: Array[RID] = [target.get_rid()]
	var fwd := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(head, head + fwd * 45.0, 1, ex)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		_marker.visible = false
		target.aim_soft = false
		return
	var c := hit["collider"] as Node
	var soft := c != null and (c.is_in_group("soft") or c.is_in_group("felt"))
	target.aim_soft = soft
	_marker.visible = true
	var n: Vector3 = hit["normal"]
	var x := n.cross(Vector3.FORWARD if absf(n.z) < 0.9 else Vector3.RIGHT).normalized()
	_marker.global_transform = Transform3D(Basis(x, n, x.cross(n)), hit["position"] + n * 0.03)
	_marker_mat.albedo_color = Color(0.3, 1.0, 0.4) if soft else Color(1.0, 0.3, 0.3)
