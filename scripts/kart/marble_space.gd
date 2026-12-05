class_name MarbleSpace
extends Node3D
## Race-only sky and decorative meteors. No collisions or gameplay randomness.
var meteors: Array[MeshInstance3D] = []
var age := 0.0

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
		add_child(meteor)
		meteors.append(meteor)

func step(dt: float, camera: Camera3D) -> void:
	age += dt
	global_position = camera.global_position
	for i in meteors.size():
		var phase := fposmod(age+float(i)*0.83,8.3)
		meteors[i].visible = phase<0.9
		(meteors[i].material_override as ShaderMaterial).set_shader_parameter("visibility",smoothstep(0,0.12,phase)*(1.0-smoothstep(0.65,0.9,phase)))
		meteors[i].position = Vector3(-600+float((i*193)%1150)+phase*470,150+float((i*97)%580)-phase*210,-1400-float(i%3)*220)
