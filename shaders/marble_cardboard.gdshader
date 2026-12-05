shader_type spatial;
render_mode cull_disabled;
uniform int surface_kind = 0; // 0: deck, 1: folded side, 2: exposed corrugated edge
uniform float piece_length = 12.0;

float hash2(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float paper_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	float along = surface_kind==0 ? UV.y : UV.x;
	float across = surface_kind==0 ? UV.x : UV.y;
	float piece = floor(along/piece_length);
	float variation = hash2(vec2(piece,3.1));
	vec3 kraft = mix(vec3(0.22,0.12,0.052),vec3(0.37,0.23,0.105),variation);
	float fibre = paper_noise(vec2(along*58.0,across*210.0));
	float pulp = paper_noise(vec2(along*16.0,across*13.0));
	kraft *= 0.92+fibre*0.1+pulp*0.08;
	float joint = min(mod(along,piece_length),piece_length-mod(along,piece_length));
	kraft *= mix(0.35,1.0,smoothstep(0.012,0.045,joint));
	float ragged = paper_noise(vec2(across*28.0,piece))*0.035;
	float patch = 1.0-smoothstep(0.68,0.75,abs(mod(across+1.25,2.5)-1.25));
	float tape = (1.0-smoothstep(0.23+ragged,0.25+ragged,joint))*patch;
	vec3 adhesive = vec3(0.38,0.25,0.12)*(0.97+0.05*paper_noise(UV*140.0));
	ALBEDO = mix(kraft,adhesive,tape*0.87);
	ROUGHNESS = mix(0.94,0.68,tape);
	SPECULAR = 0.25;
	if (surface_kind==1) {
		float crease = exp(-abs(across-0.08)*45.0);
		ALBEDO *= 1.0-crease*0.17;
	}
	if (surface_kind==2) {
		float x = (fract(along/0.11)-0.5)/0.39;
		float y = (across-0.12)/0.075;
		float flute = 1.0-smoothstep(0.55,1.0,x*x+y*y);
		ALBEDO = mix(vec3(0.57,0.38,0.2),vec3(0.13,0.075,0.035),flute);
		ROUGHNESS = 1.0;
	}
}
