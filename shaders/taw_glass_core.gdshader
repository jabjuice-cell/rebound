shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Fused coloured glass ribbons, attached to the marble so they turn as it rolls.
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = normalize(local_position);
	float angle = atan(p.z, p.x);
	float twist = angle * 3.0 + p.y * 7.0 + sin(p.y * 4.0) * 1.7;
	float ribbon = pow(0.5 + 0.5 * sin(twist), 5.0);
	float filament = pow(0.5 + 0.5 * sin(twist + 0.4), 35.0);
	float gold = pow(0.5 + 0.5 * sin(angle * 2.0 - p.y * 5.0 + 1.1), 16.0);
	vec3 blue = mix(vec3(0.012, 0.045, 0.24), vec3(0.025, 0.24, 0.6), p.y * 0.5 + 0.5);
	vec3 colour = mix(blue, vec3(0.08, 0.64, 0.76), ribbon * 0.75);
	colour = mix(colour, vec3(0.95, 0.48, 0.10), gold * 0.65);
	colour += vec3(0.11, 0.27, 0.34) * filament;
	float edge = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0);
	ALBEDO = colour;
	METALLIC = 0.18;
	ROUGHNESS = 0.13;
	SPECULAR = 0.8;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.05;
	EMISSION = colour * 0.08 + vec3(0.03, 0.16, 0.27) * edge * 0.35;
}
