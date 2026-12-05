shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float visibility = 1.0;

void fragment() {
	float core = exp(-pow((UV.y-0.5)*4.0,2.0));
	float tail = pow(UV.x,0.8)*(1.0-smoothstep(0.94,1.0,UV.x));
	ALBEDO = vec3(0.45,0.75,1.0)*3.0;
	ALPHA = core*tail*visibility;
}
