shader_type canvas_item;
// A light tilt-shift: a sharp band across the middle (where Knit is), softening towards the top and bottom.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float needle_focus = 0.0;
uniform float amount = 1.0;
uniform float focus = 0.56;  // height of the sharp band, 0 = top
uniform float sharp = 0.2;  // half-height of the fully sharp band
uniform float radius = 5.0;  // blur at the very edge, in pixels at 1080p

void fragment() {
	float k = smoothstep(sharp, 0.56, abs(SCREEN_UV.y - focus)) * amount;
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	if (k > 0.01) {
		vec2 px = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) / 1080.0 * radius * k;
		vec3 sum = c;
		for (int i = 0; i < 16; i++) {  // golden-angle disc
			float a = float(i) * 2.39996;
			sum += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 16.0) * px, k * 0.8).rgb;
		}
		c = sum / 17.0;
	}
	// A cool, contrasty bullet-time lens with subtle peripheral RGB separation.
	vec2 centre = SCREEN_UV - vec2(0.5);
	float edge = smoothstep(0.18, 0.68, length(centre));
	vec2 split = centre * 0.006 * needle_focus * edge;
	c.r = mix(c.r, textureLod(screen, SCREEN_UV + split, 0.0).r, needle_focus * 0.5);
	c.b = mix(c.b, textureLod(screen, SCREEN_UV - split, 0.0).b, needle_focus * 0.5);
	c = mix(c, (c - vec3(0.5)) * 1.12 + vec3(0.5), needle_focus);
	c *= mix(vec3(1.0), vec3(0.82, 0.96, 1.08), needle_focus);
	c *= 1.0 - edge * needle_focus * 0.3;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(vec3(g), c, 1.0 + 0.08 * amount), 1.0);  // a touch more colour, like a toy
}
