class_name KartInput
extends RefCounted
## One fixed tick. Human steering uses actual momentum, never the track tangent.
var move := Vector2.ZERO
var throttle := 0.0
var brake := 0.0
var jump := false
var charge := false
var recover := false

static func human(forward: Vector3 = Vector3.FORWARD) -> KartInput:
	var f := KartInput.new()
	var stick := Input.get_vector("move_left","move_right","move_forward","move_back")
	var right := forward.cross(Vector3.UP).normalized()
	f.move = Vector2(right.x,right.z)*stick.x
	f.throttle = maxf(maxf(0,-stick.y),Input.get_action_strength("kart_accelerate"))
	f.brake = maxf(maxf(0,stick.y),Input.get_action_strength("kart_brake"))
	f.jump = Input.is_action_just_pressed("jump")
	f.charge = Input.is_action_just_pressed("b_action")
	f.recover = Input.is_action_just_pressed("restart")
	return f

static func follow(k: ReelKart, path: Curve3D, offset: float = 0.0, top: float = -1.0, corner_margin: float = -1.0, response: float = -1.0) -> KartInput:
	var f := KartInput.new()
	var c := Rules.kart
	if top<0:
		top = float(c.top_speed)
	if corner_margin<0:
		corner_margin = float(c.ai_corner_margin)
	if response<0:
		response = float(c.ai_response)
	var lookahead := float(c.ai_lookahead)
	var s := path.get_closest_offset(k.position)
	for branch_i in k.track.branches.size():
		var branch := k.track.branches[branch_i]
		var front := branch.sample_baked(0).z
		var back := branch.sample_baked(branch.get_baked_length()).z
		var uses_tape := path==k.track.routes[branch_i+1]
		# A cut joins on a broad flared deck: do not brake for the route's short
		# tangent blend as if it were a tight physical corner.
		if uses_tape and k.position.z<front+float(c.ai_tape_plan_distance) and k.position.z>back-float(c.ai_tape_plan_distance):
			corner_margin = maxf(corner_margin,float(c.ai_tape_corner_margin))
			response = maxf(response,float(c.ai_tape_response))
			lookahead = float(c.ai_tape_lookahead)
		if uses_tape and k.position.z<front+float(c.ai_tape_brake_before) and k.position.z>front-float(c.ai_tape_brake_after):
			top = minf(top,float(c.ai_tape_entry_speed))
	var ahead := minf(s+lookahead,path.get_baked_length())
	var t := k.track.tangent(path,ahead)
	var target := path.sample_baked(ahead)+t.cross(Vector3.UP).normalized()*offset*k.track.lane_factor(k.position.z)
	var wanted := Vector2(target.x-k.position.x,target.z-k.position.z).normalized()
	var t0 := k.track.tangent(path,s)
	var t1 := k.track.tangent(path,minf(s+float(c.ai_curvature_distance),path.get_baked_length()))
	var curvature := absf(Vector2(t0.x,t0.z).angle_to(Vector2(t1.x,t1.z)))/float(c.ai_curvature_distance)
	var corner_speed := sqrt(float(c.steer_acceleration)*corner_margin/maxf(curvature,0.001))
	if k.track.guard_at_z(k.position.z)>0.8:
		corner_speed = maxf(corner_speed,top*float(c.rival_guarded_pace))
	var target_speed := minf(top,maxf(float(c.ai_min_speed),corner_speed))
	var desired := wanted*target_speed
	var current := Vector2(k.velocity.x,k.velocity.z)
	var up := k.track.road_up(path,s)
	var gravity := Vector3.DOWN*Rules.gravity_up
	gravity = gravity.slide(up)*float(Rules.physics.marble.slope_gain)
	f.move = ((desired-current)*response-Vector2(gravity.x,gravity.z))/float(c.steer_acceleration)
	f.move = f.move.limit_length(1)
	f.brake = clampf((current.length()-target_speed-1.0)/float(c.ai_brake_gain),0,1)
	for gap in k.track.gaps:
		var distance: float = float(gap.front_z)-k.position.z
		if distance<0 and distance>-float(c.jump_trigger_distance) and k.is_on_floor():
			f.jump = true
	return f
