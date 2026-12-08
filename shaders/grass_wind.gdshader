shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wind_strength : hint_range(0.0, 0.4) = 0.16;
uniform float wind_speed : hint_range(0.1, 4.0) = 1.35;
uniform float gust_scale : hint_range(0.05, 2.0) = 0.42;
uniform float blade_variation : hint_range(0.0, 1.0) = 0.32;
varying float blade_height;
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void vertex() {
	blade_height = clamp(UV.y, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = hash21(floor(world_pos.xz * 7.0));
	float broad_gust = sin(TIME * wind_speed * 0.48 + world_pos.x * 0.11 + world_pos.z * 0.09);
	float fine_wind = sin(TIME * wind_speed + world_pos.x * gust_scale + world_pos.z * gust_scale * 0.73 + seed * 6.2831);
	float sway = (broad_gust * 0.55 + fine_wind * 0.45) * wind_strength * blade_height * blade_height;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.48;
	VERTEX.x *= mix(1.0, 0.16, blade_height);
}
void fragment() {
	float height_tint = smoothstep(0.0, 1.0, blade_height);
	float variation = mix(1.0 - blade_variation, 1.0 + blade_variation, hash21(floor(UV * 13.0)));
	ALBEDO = COLOR.rgb * mix(0.68, 1.24, height_tint) * variation;
	ROUGHNESS = 0.88;
	SPECULAR = 0.22;
}
