shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Fused coloured glass ribbons, attached to the marble so they turn as it rolls.
varying vec3 local_position;
varying vec3 local_camera;
uniform float eye_open : hint_range(0.0, 1.0) = 1.0;
uniform float eye_wide : hint_range(0.0, 1.0) = 0.0;
uniform float charge_level : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	local_position = VERTEX;
	local_camera = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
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
	// Trace the view into the marble: the amber inclusion lives below the shell,
	// so perspective and refraction move it naturally behind the curved surface.
	vec3 incident = normalize(local_position - local_camera);
	vec3 inside_ray = refract(incident, p, 1.0 / 1.46);
	float t = (0.16 - local_position.z) / (abs(inside_ray.z) < 0.001 ? 0.001 : inside_ray.z);
	vec3 inclusion = local_position + inside_ray * t;
	vec2 uv_eye = (inclusion.xy - vec2(0.0, 0.045)) / 0.265;
	uv_eye.y /= max(0.025, eye_open);
	float radius = length(uv_eye);
	float eye_mask = (1.0 - smoothstep(0.94, 1.0, radius)) * step(0.0, t);
	float theta = atan(uv_eye.y, uv_eye.x);
	float fibres = sin(theta * 57.0 + radius * 15.0) * sin(theta * 23.0 - radius * 8.0);
	vec3 amber = mix(vec3(0.23, 0.065, 0.008), vec3(1.0, 0.61, 0.12), (1.0 - smoothstep(0.22, 1.0, radius)));
	amber *= 0.9 + fibres * 0.16;
	float pupil_width = mix(0.13, 0.065, charge_level) + eye_wide * 0.035;
	float pupil = 1.0 - smoothstep(0.91, 1.0, length(uv_eye / vec2(pupil_width, 0.67)));
	amber = mix(amber, vec3(0.007, 0.014, 0.022), pupil);
	// A blue veil retains the sense of glass over the eye, rather than a decal.
	float depth = clamp(t, 0.0, 0.9);
	vec3 embedded_eye = mix(amber, vec3(0.035, 0.16, 0.29), depth * 0.18);
	colour = mix(colour, embedded_eye, eye_mask * 0.94);
	float edge = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0);
	ALBEDO = colour;
	METALLIC = 0.18;
	ROUGHNESS = 0.13;
	SPECULAR = 0.8;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.05;
	EMISSION = colour * 0.08 + vec3(0.03, 0.16, 0.27) * edge * 0.35;
}
