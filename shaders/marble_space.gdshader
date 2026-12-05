shader_type sky;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i+vec3(1,0,0)), f.x), mix(hash3(i+vec3(0,1,0)), hash3(i+vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i+vec3(0,0,1)), hash3(i+vec3(1,0,1)), f.x), mix(hash3(i+vec3(0,1,1)), hash3(i+vec3(1,1,1)), f.x), f.y), f.z);
}

vec3 planet(vec3 ray, vec3 centre, float radius, vec3 tint, float bands, vec3 background) {
	float b = dot(ray, centre);
	float disc = b*b - dot(centre,centre) + radius*radius;
	if (disc <= 0.0 || b < 0.0) { return background; }
	vec3 n = normalize(ray * (b - sqrt(disc)) - centre);
	vec3 sun = normalize(vec3(-0.7,0.5,0.8));
	float light = max(0.0,dot(n,sun));
	float clouds = noise3(n*8.0)+0.45*noise3(n*24.0);
	float stripes = 0.5+0.5*sin(n.y*bands+clouds*3.5);
	vec3 surface = mix(tint*0.45,tint*1.3,stripes*0.6+clouds*0.25);
	float rim = pow(1.0-max(0.0,dot(n,-ray)),3.5);
	return surface*(0.045+light*0.95)+tint*rim*0.6*pow(light,0.4);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float cloud = noise3(d*4.0)*0.65+noise3(d*12.0)*0.25+noise3(d*35.0)*0.1;
	float belt = pow(max(0.0,1.0-abs(d.y*0.8+d.x*0.3-0.15)),8.0);
	vec3 colour = vec3(0.0015,0.002,0.009)+mix(vec3(0.015,0.009,0.055),vec3(0.025,0.07,0.12),cloud)*belt*cloud;
	vec3 cell = floor(d*650.0);
	float star = hash3(cell);
	vec3 local = fract(d*650.0)-0.5;
	float point = exp(-dot(local,local)*60.0)*step(0.985,star);
	colour += mix(vec3(0.6,0.75,1.0),vec3(1.0,0.82,0.57),hash3(cell+12.0))*point*(1.0+star*2.0);
	// Static low-frequency planet light remains in glass reflections only.
	if (AT_CUBEMAP_PASS) {
	// Huge distant worlds, with shaded limbs and storm bands, stay behind the road.
	colour = planet(d,vec3(-1.15,0.45,-2.4),0.92,vec3(0.26,0.65,0.92),22.0,colour);
	colour = planet(d,vec3(1.6,0.85,-2.8),1.18,vec3(0.95,0.39,0.16),44.0,colour);
	colour = planet(d,vec3(0.18,0.65,-3.4),0.34,vec3(0.53,0.38,0.82),9.0,colour);
	// A sparse tilted ring around the blue world, behind its opaque disc.
	vec3 centre = vec3(-1.15,0.45,-2.4);
	vec3 ring_normal = normalize(vec3(0.12,1.0,0.45));
	float denominator = dot(d,ring_normal);
	if (abs(denominator)>0.001) {
		float t = dot(centre,ring_normal)/denominator;
		vec3 p = d*t-centre;
		float r = length(p);
		float disc = dot(d,centre)*dot(d,centre)-dot(centre,centre)+0.92*0.92;
		bool behind_planet = disc>0.0 && t>dot(d,centre)-sqrt(max(0.0,disc));
		if (t>0.0 && r>1.1 && r<1.55 && !behind_planet) {
			float grain = 0.5+0.5*sin(r*260.0);
			colour = mix(colour,vec3(0.36,0.55,0.66)*(0.6+0.4*grain),0.65);
		}
	}
	}
	COLOR = colour;
}
