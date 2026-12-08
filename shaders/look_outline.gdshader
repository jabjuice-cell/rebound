shader_type spatial;
render_mode cull_front, unshaded;
// Inverted hull: the mesh again, pushed out along its normals, drawn inside-out in a dark colour.
uniform vec4 color : source_color = vec4(0.16, 0.13, 0.2, 1.0);
uniform float width = 0.03;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
