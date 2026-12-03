shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled;
// Mirror-polished steel for the ball bearings: reflects a small studio (light panels, dark horizon, warm table) plus
// the real picture behind the camera's mirror line, with a red edge so it still reads as a hazard.
// COLOR comes from the bullet: pale yellow = close enough to blink through, so the whole ball flashes.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying flat vec3 tint;

void vertex() {
	tint = COLOR.rgb;
}

vec3 studio(vec3 r) {
	vec3 sky = mix(vec3(0.62, 0.68, 0.76), vec3(0.16, 0.20, 0.27), smoothstep(0.05, 0.95, r.y));
	vec3 table = mix(vec3(0.05, 0.05, 0.07), vec3(0.34, 0.30, 0.30), smoothstep(0.1, 1.0, -r.y));
	vec3 c = mix(table, sky, smoothstep(-0.02, 0.04, r.y));
	c *= mix(1.0, 0.22, exp(-pow(abs(r.y - 0.02) * 7.0, 2.0)));  // the dark horizon line that makes metal look like metal
	float panel = smoothstep(0.30, 0.36, r.y) * smoothstep(0.74, 0.68, r.y) * smoothstep(0.42, 0.34, abs(fract(atan(r.x, r.z) / 6.2832 * 3.0) - 0.5));
	return c + vec3(1.5) * panel;
}

void fragment() {
	vec3 r = reflect(-VIEW, NORMAL);
	vec3 world_r = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
	vec2 uv = clamp(SCREEN_UV + vec2(NORMAL.x, -NORMAL.y) * 0.22, vec2(0.02), vec2(0.98));
	vec3 live = textureLod(screen, uv, 2.0).rgb;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = mix(studio(world_r), live * live, 0.32);
	c = mix(c, vec3(1.0, 0.08, 0.12), smoothstep(0.45, 0.12, facing) * 0.85);
	float cue = smoothstep(0.5, 0.7, tint.b);
	ALBEDO = mix(c, vec3(1.25, 1.2, 0.85), cue * 0.6);
}
