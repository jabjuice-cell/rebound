shader_type spatial;
// The shared toy-diorama surface: world-space procedural noise detail (seamless, no textures), a soft fresnel rim, per-kind roughness.
uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness = 0.5;
uniform float specular = 0.5;
uniform float noise_scale = 6.0;
uniform float noise_amount = 0.05;
uniform float grain = 0.0;  // >0: wood grain stretched along the local X axis
uniform float rim = 0.15;
uniform float rim_power = 3.0;
uniform float alpha = 1.0;
uniform float top_lift = 0.0;  // upward faces a bit lighter and warmer, so platform edges read

varying vec3 wpos;
varying vec3 lpos;
varying float up;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	vec3 p = wpos * noise_scale;
	float n = vnoise(p) * 0.65 + vnoise(p * 2.7) * 0.35;
	if (grain > 0.0) {
		float g = vnoise(vec3(lpos.x * 0.6, lpos.y * grain, lpos.z * grain)) ;
		n = mix(n, g, 0.6);
	}
	ALBEDO = albedo.rgb * (1.0 + (n - 0.5) * 2.0 * noise_amount);
	ALBEDO *= 1.0 + top_lift * smoothstep(0.6, 0.95, up) * vec3(1.0, 0.95, 0.8);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	ALPHA = albedo.a * alpha;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = mix(ALBEDO, vec3(1.0), 0.5) * f * rim;
}
