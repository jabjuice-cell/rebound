shader_type spatial;
render_mode cull_disabled;
uniform sampler2D yarn_texture : source_color;
uniform bool has_texture = false;
uniform vec4 yarn_colour : source_color = vec4(1.0);
uniform float progress = 0.0;
uniform float bottom = 0.0;
uniform float height = 1.6;
varying float world_height;
varying vec3 world_point;
void vertex() { world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; world_height = world_point.y; }
void fragment() {
 float edge = bottom + progress * height;
 float stitch_edge = sin(world_point.x * 95.0 + world_point.z * 65.0) * 0.022;
 if (world_height + stitch_edge > edge) discard;
 vec3 colour = yarn_colour.rgb;
 if (has_texture) colour *= texture(yarn_texture, UV).rgb;
 ALBEDO = colour;
 ROUGHNESS = 0.9;
 EMISSION = colour * (0.04 + (1.0 - smoothstep(0.0, 0.045, abs(world_height-edge))) * 0.18);
}
