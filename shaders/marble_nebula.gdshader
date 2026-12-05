shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.25,0.12,0.5,1.0);
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);}
void fragment(){
	vec2 p=UV*5.0+vec2(TIME*0.006,TIME*0.003);
	float cloud=noise2(p)*0.55+noise2(p*2.1)*0.3+noise2(p*5.2)*0.15;
	float mask=pow(max(0.0,1.0-length((UV-0.5)*1.85)),2.0);
	ALBEDO=tint.rgb*(0.5+cloud*2.0);
	ALPHA=mask*cloud*0.38;
}
