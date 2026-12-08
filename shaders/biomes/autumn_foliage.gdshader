shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 leaf_base : source_color = vec3(0.52,0.19,0.045);
uniform vec3 leaf_tip : source_color = vec3(0.92,0.55,0.12);
uniform float wind_speed : hint_range(0.0, 3.0) = 0.92;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.085;
uniform vec2 wind_direction = vec2(0.82, 0.57);
uniform float leaf_variation : hint_range(0.0, 0.5) = 0.18;
varying float shade_mix;
varying float leaf_noise;
float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
void vertex() {
    float h = clamp(UV.y, 0.0, 1.0);
    vec2 direction = normalize(wind_direction);
    float phase = dot(VERTEX.xz, direction);
    float broad_gust = sin(TIME * wind_speed * 0.52 + phase * 0.72);
    float fine_flutter = sin(TIME * wind_speed * 2.7 + phase * 2.1 + VERTEX.y * 5.0);
    float sway = (broad_gust * 0.68 + fine_flutter * 0.32) * wind_strength * h * h;
    VERTEX.x += direction.x * sway;
    VERTEX.z += direction.y * sway;
    shade_mix = h;
    leaf_noise = hash21(floor(UV * 31.0));
}
void fragment() {
    float tint = clamp(shade_mix * 0.62 + (leaf_noise - 0.5) * leaf_variation, 0.0, 1.0);
    float vein = sin(UV.x * 74.0 + sin(UV.y * 18.0) * 2.0) * 0.025;
    float edge_tint = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.82, 1.0, UV.y));
    float leaf_speckle = hash21(floor(UV * 88.0));
    vec3 leaf_color = mix(leaf_base, leaf_tip, tint);
    leaf_color = mix(leaf_color, vec3(0.22, 0.075, 0.025), smoothstep(0.90, 0.99, leaf_speckle) * 0.18);
    leaf_color *= 0.92 + edge_tint * 0.08;
    ALBEDO = leaf_color * (1.0 - abs(vein));
    ROUGHNESS = 0.9;
    SPECULAR = 0.12;
}
