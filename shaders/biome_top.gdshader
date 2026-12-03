shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D source_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 paper_tint : source_color = vec4(0.9, 0.85, 0.7, 1.0);
varying vec3 world_position;
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec3 source = texture(source_texture, world_position.xz * 0.12).rgb;
    float grain = dot(source, vec3(0.2126, 0.7152, 0.0722));
    ALBEDO = paper_tint.rgb * (0.96 + grain * 0.04);
    ROUGHNESS = 0.95;
}
