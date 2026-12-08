shader_type spatial;

uniform vec4 deep_water : source_color = vec4(0.025, 0.16, 0.24, 1.0);
uniform vec4 shallow_water : source_color = vec4(0.10, 0.42, 0.49, 1.0);
uniform vec4 foam_color : source_color = vec4(0.58, 0.78, 0.76, 1.0);
uniform float wave_strength : hint_range(0.0, 0.12) = 0.035;
uniform float wave_speed : hint_range(0.1, 3.0) = 0.85;

void vertex() {
	float wave_a = sin(VERTEX.x * 0.42 + TIME * wave_speed);
	float wave_b = cos(VERTEX.z * 0.56 - TIME * wave_speed * 0.73);
	VERTEX.y += (wave_a + wave_b) * wave_strength * 0.5;
}

void fragment() {
	float wave = sin(UV.x * 38.0 + TIME * wave_speed) * cos(UV.y * 29.0 - TIME * wave_speed * 0.8);
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float shallow_mix = clamp(0.34 + wave * 0.055 + fresnel * 0.42, 0.0, 1.0);
	ALBEDO = mix(deep_water.rgb, shallow_water.rgb, shallow_mix);
	ROUGHNESS = mix(0.24, 0.12, fresnel);
	METALLIC = 0.08;
	SPECULAR = 0.92;
	EMISSION = foam_color.rgb * max(wave - 0.91, 0.0) * 0.12;
}
