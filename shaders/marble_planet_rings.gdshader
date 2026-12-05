shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float radius=length((UV-0.5)*2.0);
	float mask=smoothstep(0.57,0.59,radius)*(1.0-smoothstep(0.93,0.95,radius));
	float sharpness=1.0-smoothstep(1.5,6.0,fwidth(radius)*750.0);
	float bands=0.5+0.5*sin(radius*750.0)*sharpness;
	ALBEDO=mix(vec3(0.12,0.22,0.3),vec3(0.63,0.75,0.8),bands);
	ALPHA=mask*0.7;
}
