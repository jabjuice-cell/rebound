shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 repeat_uv = vec2(1.0);
uniform float opacity = 1.0;
uniform float colour_amount = 0.0;
void fragment() {
    vec3 painted = texture(artwork, UV * repeat_uv).rgb;
    ALBEDO = mix(vec3(0.96, 0.94, 0.88), painted, max(0.04, colour_amount));
    ALPHA = opacity;
}
