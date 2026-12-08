shader_type spatial;
render_mode cull_disabled;

uniform float wind_strength : hint_range(0.0, 0.25) = 0.045;
uniform float wind_speed : hint_range(0.1, 3.0) = 0.72;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_factor = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float sway = sin(TIME * wind_speed + world_pos.x * 0.16 + world_pos.z * 0.13);
	VERTEX.x += sway * wind_strength * height_factor;
	VERTEX.z += sway * wind_strength * 0.32 * height_factor;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.88;
}
