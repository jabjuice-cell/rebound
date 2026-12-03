class_name MarbleSkid
extends Node3D
## Short paired skid streaks. Geometry and fade advance only on physics ticks.
var samples: Array[Dictionary] = []
var mesh := ImmediateMesh.new()
var material := StandardMaterial3D.new()
var tick := 0

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(mi)

func reset() -> void:
	samples.clear()
	mesh.clear_surfaces()

func step(active: bool, contact: Vector3, right: Vector3, dt: float) -> void:
	for sample in samples:
		sample.age = float(sample.age)+dt
	while not samples.is_empty() and float(samples[0].age)>float(Rules.kart.skid_life):
		samples.pop_front()
	if active and (samples.is_empty() or contact.distance_to(samples.back().p)>float(Rules.kart.skid_spacing)):
		samples.append({"p":contact,"right":right,"age":0.0,"active":true})
	elif not active and not samples.is_empty():
		samples.back().active = false
	tick += 1
	if tick%3 != 0:
		return
	mesh.clear_surfaces()
	if samples.size()<2:
		return
	var has_segment := false
	for i in samples.size()-1:
		has_segment = has_segment or bool(samples[i].active)
	if not has_segment:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	for i in range(1,samples.size()):
		var a := samples[i-1]
		var b := samples[i]
		if not a.active:
			continue
		for side in [-1.0,1.0]:
			var offset: float = float(Rules.kart.skid_offset)*float(side)
			var width := float(Rules.kart.skid_width)/2
			var vertices := [a.p+a.right*(offset-width),a.p+a.right*(offset+width),b.p+b.right*(offset-width),
				b.p+b.right*(offset-width),a.p+a.right*(offset+width),b.p+b.right*(offset+width)]
			for v in vertices:
				mesh.surface_set_color(Color(0.16,0.5,0.65,0.8*(1.0-float(a.age)/float(Rules.kart.skid_life))))
				mesh.surface_add_vertex(v)
	mesh.surface_end()
