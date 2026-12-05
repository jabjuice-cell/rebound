shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D source_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float reveal_start = 0.0;
uniform float reveal_end = 40.0;
uniform float constant_colour = -1.0;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
    vec3 weights = pow(abs(normalize(world_normal)), vec3(4.0));
    weights /= max(weights.x + weights.y + weights.z, 0.001);
    vec3 colour = texture(source_texture, world_position.yz * 0.2).rgb * weights.x
        + texture(source_texture, world_position.xz * 0.2).rgb * weights.y
        + texture(source_texture, world_position.xy * 0.2).rgb * weights.z;
    float grain = dot(colour, vec3(0.2126, 0.7152, 0.0722));
    float colour_amount = smoothstep(reveal_start, reveal_end, world_position.y);
    if (constant_colour >= 0.0) { colour_amount = constant_colour; }
    ALBEDO = mix(vec3(0.96, 0.94, 0.88) * (0.96 + grain * 0.04), colour, colour_amount);
    ROUGHNESS = 0.95;
}
