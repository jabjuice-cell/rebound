class_name KartInput
extends RefCounted
## One fixed tick. Human input uses stable world axes; only rivals/tests follow a path.
var move := Vector2.ZERO
var jump := false
var charge := false
var recover := false

static func human() -> KartInput:
	var f := KartInput.new()
	f.move = Input.get_vector("move_left","move_right","move_forward","move_back")
	f.jump = Input.is_action_just_pressed("jump")
	f.charge = Input.is_action_just_pressed("b_action")
	f.recover = Input.is_action_just_pressed("restart")
	return f

static func follow(k: ReelKart, path: Curve3D, offset: float = 0.0, top: float = -1.0) -> KartInput:
	var f := KartInput.new()
	var c := Rules.kart
	if top<0:
		top = float(c.top_speed)
	var s := path.get_closest_offset(k.position)
	for branch in k.track.branches:
		var front := branch.sample_baked(0).z
		var back := branch.sample_baked(branch.get_baked_length()).z
		var middle := Vector3(0,k.track.height_at_z((front+back)/2),(front+back)/2)
		var uses_tape := absf(path.sample_baked(path.get_closest_offset(middle)).x)<1.0
		if uses_tape and k.position.z<front+float(c.ai_tape_brake_before) and k.position.z>front-float(c.ai_tape_brake_after):
			top = minf(top,float(c.ai_tape_entry_speed))
	var ahead := minf(s+float(c.ai_lookahead),path.get_baked_length())
	var t := k.track.tangent(path,ahead)
	var target := path.sample_baked(ahead)+t.cross(Vector3.UP).normalized()*offset*k.track.lane_factor(k.position.z)
	var wanted := Vector2(target.x-k.position.x,target.z-k.position.z).normalized()
	var t0 := k.track.tangent(path,s)
	var t1 := k.track.tangent(path,minf(s+float(c.ai_curvature_distance),path.get_baked_length()))
	var curvature := absf(Vector2(t0.x,t0.z).angle_to(Vector2(t1.x,t1.z)))/float(c.ai_curvature_distance)
	var corner_speed := sqrt(float(c.steer_acceleration)*float(c.ai_corner_margin)/maxf(curvature,0.001))
	var desired := wanted*minf(top,maxf(float(c.ai_min_speed),corner_speed))
	var current := Vector2(k.velocity.x,k.velocity.z)
	var up := k.track.road_up(path,s)
	var gravity := Vector3.DOWN*Rules.gravity_up
	gravity = gravity.slide(up)*float(Rules.physics.marble.slope_gain)
	f.move = ((desired-current)*float(c.ai_response)-Vector2(gravity.x,gravity.z))/float(c.steer_acceleration)
	f.move = f.move.limit_length(1)
	for gap in k.track.gaps:
		var distance: float = float(gap.front_z)-k.position.z
		if distance<0 and distance>-float(c.jump_trigger_distance) and k.is_on_floor():
			f.jump = true
	return f
