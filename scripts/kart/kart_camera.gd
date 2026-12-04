class_name KartCamera
extends Camera3D
var target: ReelKart
var initialized := false
var direction := Vector3.FORWARD

func step(dt: float) -> void:
	var c := Rules.kart
	# The first kart-style chase view: behind the actual rolling direction, not a curve.
	var heading := target.forward()
	direction = direction.lerp(heading,1-exp(-float(c.camera_heading_follow)*dt)).normalized() if initialized else heading
	var wanted := target.position-direction*float(c.camera_distance)+Vector3.UP*float(c.camera_height)
	var road := target.track.nearest_road(wanted)
	if Vector2(wanted.x-road.x,wanted.z-road.z).length()<float(c.track_width):
		wanted.y = maxf(wanted.y,target.track.height_at_z(wanted.z)+2.2)
	position = position.lerp(wanted,1-exp(-float(c.camera_follow)*dt)) if initialized else wanted
	var ahead := target.position+direction*float(c.camera_lookahead)
	ahead.y = target.track.height_at_z(ahead.z)+0.8
	look_at(ahead)
	initialized = true
	fov = lerpf(fov,float(c.camera_boost_fov) if target.charge_left>0 else float(c.camera_fov),1-exp(-float(c.camera_follow)*dt))
