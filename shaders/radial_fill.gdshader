shader_type spatial;
// Blink cooldown icon: a disc that fills clockwise from 12 o'clock as `fill` goes 0 -> 1.
// Always faces the camera and draws on top of the character.
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fill_color : source_color = vec4(1.0, 0.8, 0.2, 1.0);
uniform vec4 empty_color : source_color = vec4(0.1, 0.08, 0.15, 0.45);

void vertex() {
	// billboard: keep the quad's position, take the camera's rotation
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.x, -p.y);  // 0 at the top, increasing clockwise
	if (a < 0.0) {
		a += TAU;
	}
	float filled = step(a, fill * TAU);
	vec4 col = mix(empty_color, fill_color, filled);
	float ring = smoothstep(0.82, 0.9, r);
	ALBEDO = mix(col.rgb, vec3(1.0), ring);
	ALPHA = max(col.a, ring * 0.95);
}
