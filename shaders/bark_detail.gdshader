shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 bark_dark : source_color = vec3(0.105, 0.061, 0.034);
uniform vec3 bark_light : source_color = vec3(0.31, 0.19, 0.105);
uniform float groove_scale : hint_range(2.0, 32.0) = 13.0;
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	float grain = sin(UV.x * groove_scale * 6.2831 + sin(UV.y * 17.0) * 0.65);
	float fine_grain = hash12(floor(UV * vec2(90.0, 48.0)));
	float grooves = smoothstep(-0.25, 0.75, grain);
	vec3 bark = mix(bark_dark, bark_light, grooves * 0.72 + fine_grain * 0.18);
	float variation = 0.88 + 0.12 * sin(UV.y * 24.0 + UV.x * 9.0);
	ALBEDO = bark * variation;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
