class_name KartCamera
extends Camera3D
var target: ReelKart
var initialized := false

func step(dt: float) -> void:
	var c := Rules.kart
	# Fixed yaw: forward input never turns with a curve or with the marble's velocity.
	var wanted := target.position+Vector3(0,float(c.camera_height),float(c.camera_distance))
	wanted.y = maxf(wanted.y,target.track.height_at_z(wanted.z)+1.8)
	position = position.lerp(wanted,1-exp(-float(c.camera_follow)*dt)) if initialized else wanted
	var ahead := target.position+Vector3(0,0,-float(c.camera_lookahead))
	ahead.y = target.track.height_at_z(ahead.z)+0.8
	look_at(ahead)
	initialized = true
	fov = lerpf(fov,float(c.camera_boost_fov) if target.charge_left>0 else float(c.camera_fov),1-exp(-float(c.camera_follow)*dt))
