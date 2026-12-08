shader_type spatial;
render_mode cull_disabled;

uniform float wind_strength : hint_range(0.0, 0.35) = 0.12;
uniform float wind_speed : hint_range(0.1, 4.0) = 1.35;

void vertex() {
	float tip = clamp(UV.y, 0.0, 1.0);
	VERTEX.x *= mix(1.0, 0.12, tip);
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * wind_speed + world_pos.x * 0.42 + world_pos.z * 0.31);
	float sway = gust * wind_strength * tip * tip;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.42;
}

void fragment() {
	float tip_light = mix(0.72, 1.18, clamp(UV.y, 0.0, 1.0));
	ALBEDO = COLOR.rgb * tip_light;
	ROUGHNESS = 0.94;
}
