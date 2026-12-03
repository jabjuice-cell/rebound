class_name KartInput
extends RefCounted
## One physics tick. Humans, rivals and tests use exactly this interface.
var steer: float = 0.0
var go: float = 0.0
var brake: float = 0.0
var tap: bool = false
var drift: bool = false
var recover: bool = false

static func human() -> KartInput:
	var f := KartInput.new()
	f.steer = Input.get_axis("move_left", "move_right")
	f.go = Input.get_action_strength("kart_go")
	f.brake = Input.get_action_strength("kart_brake")
	f.tap = Input.is_action_just_pressed("jump")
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
	var t := (path.sample_baked(minf(ahead + 1.0, path.get_baked_length())) - path.sample_baked(maxf(ahead - 1.0, 0.0))).normalized()
	target += t.cross(Vector3.UP) * offset
	var wanted := target - k.position
	wanted.y = 0
	var angle := k.forward().signed_angle_to(wanted.normalized(), Vector3.UP)
	f.steer = clampf(-angle * float(Rules.kart.ai_steering_gain), -1.0, 1.0)
	f.go = 1.0 if k.speed < top else 0.0
	return f
