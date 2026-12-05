shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(0.2,0.6,0.9,1.0);
uniform vec4 light_tint : source_color = vec4(0.8,0.9,1.0,1.0);
uniform int planet_kind = 0;
uniform float band_count = 85.0;
varying vec3 surface_direction;
varying vec3 world_normal;

float hash3(vec3 p) { p=fract(p*0.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z); }
float noise3(vec3 p) {
	vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}
float fbm(vec3 p) {
	float value=0.0,amplitude=0.5;
	for(int i=0;i<7;i++){value+=noise3(p)*amplitude;p=p*2.03+vec3(13.1,7.2,19.6);amplitude*=0.49;}
	return value;
}
void vertex() {
	surface_direction=normalize(VERTEX);
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(surface_direction);
	float broad=fbm(n*6.0);
	float detail=fbm(n*110.0);
	float micro=noise3(n*720.0);
	float latitude=n.y+(broad-0.5)*0.13;
	float bands=0.5+0.5*sin(latitude*band_count+fbm(n*22.0)*2.1);
	vec3 colour=mix(tint.rgb*0.43,light_tint.rgb,bands*0.65+detail*0.2);
	// Storm filaments and small turbulent cloud cells remain sharp at close range.
	float filaments=pow(max(0.0,1.0-abs(detail-0.5)*7.0),5.0);
	colour=mix(colour,light_tint.rgb,filaments*0.13);
	colour*=0.88+detail*0.2+micro*0.045;
	vec2 storm_delta=vec2(n.x-0.18,(n.y+0.19)*2.7);
	float storm_radius=length(storm_delta);
	float storm_mask=1.0-smoothstep(0.13,0.22,storm_radius);
	float cyclone=0.5+0.5*sin(atan(storm_delta.y,storm_delta.x)*2.0+storm_radius*100.0+detail*2.0);
	vec3 storm_colour=mix(tint.rgb*0.4,light_tint.rgb*0.85,cyclone);
	colour=mix(colour,storm_colour,storm_mask*0.75);
	if(planet_kind==1) {
		float continents=smoothstep(0.45,0.54,broad+detail*0.12);
		colour=mix(tint.rgb*0.42,light_tint.rgb*0.8,continents);
		colour=mix(colour,vec3(0.86,0.92,1.0),smoothstep(0.68,0.9,abs(n.y)+detail*0.12));
		colour*=0.8+detail*0.3+micro*0.08;
	}
	if(planet_kind==2) {
		float cells=noise3(n*85.0);
		float craters=smoothstep(0.35,0.47,cells)*(1.0-smoothstep(0.47,0.55,cells));
		colour=mix(tint.rgb*0.32,light_tint.rgb,broad)*mix(0.7,1.1,detail);
		colour*=1.0-craters*0.32;
		colour+=micro*0.025;
	}
	vec3 sun=normalize(vec3(-0.7,0.5,0.8));
	float daylight=max(0.0,dot(normalize(world_normal),sun));
	float rim=pow(1.0-max(0.0,dot(normalize(NORMAL),normalize(VIEW))),4.0);
	ALBEDO=colour*(0.035+daylight)+tint.rgb*rim*0.4*sqrt(daylight);
}
