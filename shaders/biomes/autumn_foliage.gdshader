shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 leaf_base : source_color = vec3(0.52,0.19,0.045);
uniform vec3 leaf_tip : source_color = vec3(0.92,0.55,0.12);
uniform float wind_speed : hint_range(0.0, 3.0) = 0.8;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.075;
varying float shade_mix;
void vertex() {
 float h = clamp(UV.y, 0.0, 1.0);
 float gust = sin(TIME * wind_speed + VERTEX.x * 1.8 + VERTEX.z * 1.4);
 float flutter = sin(TIME * wind_speed * 3.1 + VERTEX.y * 7.0 + VERTEX.x * 5.0);
 VERTEX.x += (gust * 0.72 + flutter * 0.28) * wind_strength * h;
 VERTEX.z += gust * wind_strength * 0.38 * h;
 shade_mix = h;
}
void fragment() {
 ALBEDO = mix(leaf_base, leaf_tip, shade_mix * 0.62);
 ROUGHNESS = 0.88;
}
