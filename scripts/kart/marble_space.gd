class_name MarbleSpace
extends Node3D
## Race-only sky and decorative meteors. No collisions or gameplay randomness.
var meteors: Array[MeshInstance3D] = []
var age := 0.0
var meteor_root: Node3D
var planets: Array[MeshInstance3D] = []
var asteroids: Array[MeshInstance3D] = []
var moon_orbit: Node3D

func build(race: Node3D) -> void:
	for child in race.get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment.duplicate()
			var sky := Sky.new()
			var material := ShaderMaterial.new()
			material.shader = preload("res://shaders/marble_space.gdshader")
			sky.sky_material = material
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("a7bbef")
			env.ambient_light_energy = 0.4
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
			env.tonemap_exposure = 0.85
			env.glow_intensity = 0.45
			child.environment = env
		elif child is DirectionalLight3D:
			child.light_energy = 1.3
			child.light_color = Color("fff1de")
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30,-135,0)
	fill.light_energy = 0.8
	fill.light_color = Color("8ab9ff")
	add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(35,160,0)
	rim.light_energy = 0.6
	rim.light_color = Color("edbaff")
	add_child(rim)
	_build_worlds()
	meteor_root = Node3D.new()
	add_child(meteor_root)
	var trail := ShaderMaterial.new()
	trail.shader = preload("res://shaders/marble_meteor.gdshader")
	for i in 10:
		var meteor := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(240,5.0)
		meteor.mesh = quad
		meteor.material_override = trail.duplicate()
		meteor.rotation.z = -0.42
		meteor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		meteor_root.add_child(meteor)
		meteors.append(meteor)

func step(dt: float, camera: Camera3D) -> void:
	age += dt
	meteor_root.global_position = camera.global_position
	for i in planets.size():
		planets[i].rotate(Vector3.UP,dt*(0.004+float(i)*0.001))
	moon_orbit.rotate(Vector3.UP,dt*0.035)
	for i in asteroids.size():
		asteroids[i].rotate(Vector3(0.3,0.8,0.2).normalized(),dt*(0.035+float(i%7)*0.013))
	for i in meteors.size():
		var phase := fposmod(age+float(i)*0.83,8.3)
		meteors[i].visible = phase<0.9
		(meteors[i].material_override as ShaderMaterial).set_shader_parameter("visibility",smoothstep(0,0.12,phase)*(1.0-smoothstep(0.65,0.9,phase)))
		meteors[i].position = Vector3(-600+float((i*193)%1150)+phase*470,150+float((i*97)%580)-phase*210,-1400-float(i%3)*220)

func _world(position_: Vector3, radius: float, colour: Color, light: Color, kind: int, bands: float) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius*2
	sphere.radial_segments = 256
	sphere.rings = 128
	body.mesh = sphere
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/marble_planet.gdshader")
	material.set_shader_parameter("tint",colour)
	material.set_shader_parameter("light_tint",light)
	material.set_shader_parameter("planet_kind",kind)
	material.set_shader_parameter("band_count",bands)
	body.material_override = material
	body.position = position_
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	planets.append(body)
	return body

func _build_worlds() -> void:
	var blue := _world(Vector3(-1300,650,-2300),850,Color("3577b5"),Color("b3d9ec"),0,36)
	_world(Vector3(1900,1050,-4000),1400,Color("af5931"),Color("f5ce8b"),0,65)
	_world(Vector3(-100,750,-4400),430,Color("88779f"),Color("d0c6d7"),2,0)
	_world(Vector3(760,-320,-1100),350,Color("7c3d52"),Color("d9928b"),1,0)
	_world(Vector3(250,1100,-5600),600,Color("254d66"),Color("acb6da"),1,0)
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3400,3400)
	ring.mesh = plane
	var ring_material := ShaderMaterial.new()
	ring_material.shader = preload("res://shaders/marble_planet_rings.gdshader")
	ring.material_override = ring_material
	ring.rotation = Vector3(0.3,0,0.24)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blue.add_child(ring)
	moon_orbit = Node3D.new()
	moon_orbit.position = blue.position
	moon_orbit.rotation.z = 0.3
	add_child(moon_orbit)
	var moon := _world(Vector3.ZERO,115,Color("96928a"),Color("e1d6c4"),2,0)
	moon.reparent(moon_orbit)
	moon.position = Vector3(1150,200,100)
	var rock_material := ShaderMaterial.new()
	rock_material.shader = preload("res://shaders/marble_asteroid.gdshader")
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1
	rock_mesh.height = 2
	rock_mesh.radial_segments = 10
	rock_mesh.rings = 6
	for i in 42:
		var region := i/14
		var z := -350.0-float(region)*550-float((i*73)%240)
		var y := lerpf(float(Rules.kart.start_height),float(Rules.kart.finish_height),(-z+20)/1810.0)
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.material_override = rock_material
		rock.position = Vector3((-1 if i%2==0 else 1)*(85+(i*31)%95),y-18+float((i*17)%76),z)
		rock.scale = Vector3(1.0,0.73,1.12)*(2.0+float(i%5)*1.2)
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)
		asteroids.append(rock)
	for i in 3:
		var cloud := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2200,1200)
		cloud.mesh = quad
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/marble_nebula.gdshader")
		material.set_shader_parameter("tint",[Color("30568a"),Color("6e306c"),Color("237276")][i])
		cloud.material_override = material
		cloud.position = Vector3(-700 if i%2==0 else 900,600,-2600-i*1300)
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
