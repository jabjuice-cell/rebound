shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D artwork : source_color, filter_linear_mipmap;
void fragment() {
    vec4 p = texture(artwork, UV);
    float ink = 1.0 - min(min(p.r, p.g), p.b);
    if (ink < 0.055) discard;
    ALBEDO = p.rgb;
    ALPHA = smoothstep(0.055, 0.13, ink);
    ROUGHNESS = 1.0;
}
