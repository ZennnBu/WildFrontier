shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_water : source_color = vec4(0.018, 0.105, 0.17, 1.0);
uniform vec4 shallow_water : source_color = vec4(0.10, 0.39, 0.43, 1.0);
uniform vec4 foam_color : source_color = vec4(0.72, 0.88, 0.82, 1.0);
uniform float wave_strength : hint_range(0.0, 0.12) = 0.042;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.92;
uniform float ripple_scale : hint_range(4.0, 90.0) = 38.0;
uniform float clarity : hint_range(0.0, 1.0) = 0.72;
void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave_a = sin(world_pos.x * 0.34 + TIME * wave_speed);
	float wave_b = cos(world_pos.z * 0.48 - TIME * wave_speed * 0.72);
	float cross_wave = sin((world_pos.x + world_pos.z) * 0.22 + TIME * wave_speed * 0.55);
	VERTEX.y += (wave_a * 0.52 + wave_b * 0.34 + cross_wave * 0.14) * wave_strength;
}
void fragment() {
	float t = TIME * wave_speed;
	float ripple_a = sin(UV.x * ripple_scale + t) * cos(UV.y * ripple_scale * 0.72 - t * 0.82);
	float ripple_b = sin((UV.x + UV.y) * ripple_scale * 0.48 - t * 0.55);
	float ripple = ripple_a * 0.65 + ripple_b * 0.35;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.2);
	float shallow_mix = clamp(0.24 + fresnel * 0.42 + ripple * 0.045, 0.0, 1.0);
	vec3 water_color = mix(deep_water.rgb, shallow_water.rgb, shallow_mix * clarity + (1.0 - clarity) * 0.35);
	float glint = smoothstep(0.90, 1.0, ripple * 0.5 + 0.5) * (0.12 + fresnel * 0.5);
	ALBEDO = water_color + foam_color.rgb * glint * 0.24;
	ROUGHNESS = mix(0.19, 0.08, fresnel);
	METALLIC = 0.04;
	SPECULAR = 0.92;
	EMISSION = foam_color.rgb * glint * 0.035;
}
