shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 ground_base : source_color = vec3(0.48,0.34,0.17);
uniform vec3 ground_accent : source_color = vec3(0.72,0.56,0.29);
uniform float detail_scale = 18.0;
void fragment() {
 float n = sin(UV.x * detail_scale + sin(UV.y * detail_scale * 0.7)) * cos(UV.y * detail_scale * 0.8);
 float fleck = fract(sin(dot(floor(UV * 240.0), vec2(127.1, 311.7))) * 43758.5453);
 float blend = clamp(0.5 + n * 0.16 + (fleck - 0.5) * 0.18, 0.0, 1.0);
 ALBEDO = mix(ground_base, ground_accent, blend);
 ROUGHNESS = 0.96;
}
