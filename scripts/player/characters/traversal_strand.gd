extends MeshInstance3D
## Lightweight tube for an actual yarn/cord path, independent of level builders.
func draw_path(points: Array, color: Color, radius: float = 0.025) -> void:
	if points.size() < 2:
		visible = false
		return
	visible = true
	var vertices := PackedVector3Array()
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var direction := (b - a).normalized()
		if a.distance_squared_to(b) < 0.00001: continue
		var side := direction.cross(Vector3.UP if absf(direction.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := direction.cross(side).normalized()
		for j in 6:
			var u := TAU * j / 6.0
			var v := TAU * (j + 1) / 6.0
			var edge_a := (side * cos(u) + up * sin(u)) * radius
			var edge_b := (side * cos(v) + up * sin(v)) * radius
			vertices.append_array(PackedVector3Array([a + edge_a, b + edge_a, b + edge_b, a + edge_a, b + edge_b, a + edge_b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var tube := ArrayMesh.new()
	if not vertices.is_empty(): tube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = tube
	if material_override == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = mat
	(material_override as StandardMaterial3D).albedo_color = color
