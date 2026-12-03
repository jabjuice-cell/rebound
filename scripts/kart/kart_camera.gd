class_name KartCamera
extends Camera3D
var target: ReelKart
var initialized := false
var direction := Vector3.FORWARD

func step(dt: float) -> void:
	var c := Rules.kart
	var t := target.track.tangent(target.track.curve,target.progress+float(c.camera_lookahead))
	t.y = 0
	t = t.normalized()
	# Look along the track through climbs and switchbacks, rather than whipping on a skid.
	direction = direction.lerp(t,1-exp(-float(c.camera_follow)*dt)).normalized() if initialized else t
	var wanted := target.position-direction*float(c.camera_distance)+Vector3.UP*float(c.camera_height)
	var under := target.track.nearest_road(wanted)
	if Vector2(under.x-wanted.x,under.z-wanted.z).length()<float(c.track_width):
		wanted.y = maxf(wanted.y,under.y+1.8)
	position = position.lerp(wanted,1-exp(-float(c.camera_follow)*dt)) if initialized else wanted
	var ahead := target.track.nearest_road(target.position+direction*float(c.camera_lookahead))
	look_at(ahead+Vector3.UP*0.8)
	initialized = true
	fov = lerpf(fov,float(c.camera_boost_fov) if target.speed>float(c.top_speed) else float(c.camera_fov),1-exp(-float(c.camera_follow)*dt))
