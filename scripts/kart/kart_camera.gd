class_name KartCamera
extends Camera3D
var target: ReelKart
var initialized := false

func step(dt: float) -> void:
	var c := Rules.kart
	var dir := target.forward()
	var wanted := target.position - dir * float(c.camera_distance) + Vector3.UP * float(c.camera_height)
	position = position.lerp(wanted, 1.0 - exp(-float(c.camera_follow) * dt)) if initialized else wanted
	initialized = true
	look_at(target.position + dir * float(c.camera_lookahead) + Vector3.UP)
	fov = lerpf(fov, float(c.camera_boost_fov) if target.boost_left > 0 else float(c.camera_fov), 1 - exp(-float(c.camera_follow) * dt))
