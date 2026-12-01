shader_type spatial;
// Felt (world triplanar Fabric034, like CraftMat.felt) with the embroidery motif projected on side faces only.
// Top and bottom faces (|normal.y| >= 0.6) stay plain felt.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_gray, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D border_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tex_scale = 0.6;
uniform float band_height = 1.2;  // metres per border repeat (image aspect 3:1)
uniform float normal_scale = 0.5;
uniform float rim_amount = 0.55;
uniform float rim_tint_amount = 0.75;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec2 ux = wpos.zy * tex_scale;
	vec2 uy = wpos.xz * tex_scale;
	vec2 uz = wpos.xy * tex_scale;
	vec3 col = texture(albedo_tex, ux).rgb * w.x + texture(albedo_tex, uy).rgb * w.y + texture(albedo_tex, uz).rgb * w.z;
	float rough = texture(rough_tex, ux).r * w.x + texture(rough_tex, uy).r * w.y + texture(rough_tex, uz).r * w.z;
	vec3 tx = texture(normal_tex, ux).xyz * 2.0 - 1.0;
	vec3 ty = texture(normal_tex, uy).xyz * 2.0 - 1.0;
	vec3 tz = texture(normal_tex, uz).xyz * 2.0 - 1.0;
	vec3 pn = n + normal_scale * (w.x * vec3(0.0, tx.y, tx.x) + w.y * vec3(ty.x, 0.0, ty.y) + w.z * vec3(tz.x, tz.y, 0.0));
	vec3 albedo = col * tint.rgb;

	float side = 1.0 - smoothstep(0.5, 0.6, abs(n.y));
	float horiz = (abs(n.x) > abs(n.z)) ? wpos.z : wpos.x;
	vec3 bd = texture(border_tex, vec2(horiz / (band_height * 3.0), -wpos.y / band_height)).rgb;
	float mx = max(bd.r, max(bd.g, bd.b));
	float sat = (mx - min(bd.r, min(bd.g, bd.b))) / max(mx, 0.001);
	float thread = smoothstep(0.12, 0.35, sat);  // coloured thread; the cream background takes the felt colour
	vec3 felt_part = albedo * clamp(bd * 1.2, 0.0, 1.0);
	albedo = mix(albedo, mix(felt_part, bd, thread), side);

	ALBEDO = albedo;
	ROUGHNESS = rough;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(pn), 0.0)).xyz);
	RIM = rim_amount;
	RIM_TINT = rim_tint_amount;
}
