shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wind_strength : hint_range(0.0, 0.3) = 0.055;
uniform float wind_speed : hint_range(0.1, 3.0) = 0.78;
uniform vec3 leaf_tint : source_color = vec3(0.82, 1.0, 0.78);
uniform float flutter_strength : hint_range(0.0, 0.22) = 0.075;
uniform float branch_sway : hint_range(0.0, 0.3) = 0.11;
varying float leaf_light;
void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_factor = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float phase = world_pos.x * 0.16 + world_pos.z * 0.13;
	float slow_sway = sin(TIME * wind_speed * 0.42 + phase);
	float broad_gust = sin(TIME * wind_speed * 0.68 + phase * 0.42);
	float quick_sway = sin(TIME * wind_speed * 1.75 + phase * 2.4);
	float flutter = sin(TIME * wind_speed * 3.8 + VERTEX.x * 8.0 + VERTEX.y * 5.0 + phase);
	float sway = (slow_sway * 0.42 + broad_gust * 0.34 + quick_sway * 0.24) * wind_strength * height_factor;
	VERTEX.x += sway + flutter * flutter_strength * height_factor;
	VERTEX.z += sway * 0.52 + flutter * flutter_strength * 0.42 * height_factor;
	VERTEX.y += sin(TIME * wind_speed + phase) * branch_sway * height_factor * 0.12;
	leaf_light = 0.84 + 0.16 * sin(TIME * 0.35 + phase + flutter * 0.2);
}
void fragment() {
	vec3 color = COLOR.rgb * leaf_tint * leaf_light;
	ALBEDO = color;
	ROUGHNESS = 0.82;
	SPECULAR = 0.28;
	BACKLIGHT = color * 0.16;
}
