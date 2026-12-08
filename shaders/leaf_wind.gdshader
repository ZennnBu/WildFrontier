shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wind_strength : hint_range(0.0, 0.3) = 0.055;
uniform float wind_speed : hint_range(0.1, 3.0) = 0.78;
uniform vec3 leaf_tint : source_color = vec3(0.82, 1.0, 0.78);
varying float leaf_light;
void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_factor = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float phase = world_pos.x * 0.16 + world_pos.z * 0.13;
	float slow_sway = sin(TIME * wind_speed * 0.55 + phase);
	float quick_sway = sin(TIME * wind_speed + phase * 1.7);
	float sway = (slow_sway * 0.7 + quick_sway * 0.3) * wind_strength * height_factor;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.32;
	leaf_light = 0.88 + 0.12 * sin(TIME * 0.35 + phase);
}
void fragment() {
	vec3 color = COLOR.rgb * leaf_tint * leaf_light;
	ALBEDO = color;
	ROUGHNESS = 0.82;
	SPECULAR = 0.28;
	BACKLIGHT = color * 0.16;
}
