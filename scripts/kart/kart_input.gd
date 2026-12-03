class_name KartInput
extends RefCounted
## Legacy file name; a tick of marble-run input, shared by humans, rivals and tests.
var move := Vector2.ZERO # World X/Z, already converted from the human camera's axes.
var jump := false
var drift := false
var recover := false

static func human(camera_forward: Vector3 = Vector3.FORWARD) -> KartInput:
	var f := KartInput.new()
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	camera_forward.y = 0
	camera_forward = camera_forward.normalized()
	var right := camera_forward.cross(Vector3.UP)
	var wish := right*stick.x - camera_forward*stick.y
	f.move = Vector2(wish.x,wish.z)
	f.jump = Input.is_action_just_pressed("jump")
	f.drift = Input.is_action_pressed("b_action")
	f.recover = Input.is_action_just_pressed("restart")
	return f

static func follow(k: ReelKart, path: Curve3D, offset: float = 0.0, top: float = -1.0) -> KartInput:
	var f := KartInput.new()
	if top < 0:
		top = float(Rules.kart.top_speed)
	var s := path.get_closest_offset(k.position)
	var ahead := minf(s + float(Rules.kart.ai_lookahead), path.get_baked_length())
	var target := path.sample_baked(ahead)
	var t := k.track.tangent(path,ahead)
	target += t.cross(Vector3.UP).normalized()*offset
	var wanted := Vector2(target.x-k.position.x,target.z-k.position.z)
	# Analogue stick strength controls speed; the same controller handles the turns.
	f.move = wanted.normalized()*clampf(top/float(Rules.kart.top_speed),0,1)
	return f
