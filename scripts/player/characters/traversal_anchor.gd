class_name TraversalAnchor
extends Node3D
## Reusable sockets for future level authoring. This script does not modify any existing level.
enum Kind { NEEDLE_EYE, YARN_GUIDE, YOYO_HOOK }
@export var kind: Kind = Kind.NEEDLE_EYE
@export_range(0.13, 0.5) var aperture_radius := 0.28
@export var exit_offset := Vector3(0, 0, -5)
@export var exit_anchor: NodePath
@export var neighbors: Array[NodePath] = []
@export var is_exit := false
@export var show_socket := true
func _ready() -> void:
	add_to_group(["needle_eye", "yarn_guide", "yoyo_hook"][kind])
	set_meta("aperture_radius", aperture_radius)
	set_meta("thread_exit", is_exit)
	if show_socket:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = aperture_radius
		torus.outer_radius = aperture_radius + 0.055
		ring.mesh = torus
		ring.rotation.x = PI * 0.5
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("e8c66a") if kind != Kind.YOYO_HOOK else Color("67d5df")
		mat.metallic = 0.65
		mat.roughness = 0.25
		ring.material_override = mat
		add_child(ring)
func yarn_exit() -> Vector3:
	var end := get_node_or_null(exit_anchor) as Node3D if not exit_anchor.is_empty() else null
	return end.global_position if end != null else to_global(exit_offset)
func guide_neighbors() -> Array:
	var out := []
	if neighbors.is_empty(): return get_tree().get_nodes_in_group("yarn_guide")
	for path in neighbors:
		var node := get_node_or_null(path)
		if node is Node3D: out.append(node)
	return out
