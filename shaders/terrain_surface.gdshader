shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_position;
varying vec3 world_normal;
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += noise2(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return value;
}
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float macro_noise = fbm(world_position.xz * 0.052);
	float mid_noise = fbm(world_position.xz * 0.31);
	float micro_noise = noise2(world_position.xz * 2.8);
	float grain = noise2(world_position.xz * 8.5);
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float elevation = clamp(world_position.y * 0.035, -0.2, 0.35);
	vec3 deep_grass = vec3(0.065, 0.16, 0.055);
	vec3 lush_grass = vec3(0.12, 0.29, 0.085);
	vec3 sun_dried_grass = vec3(0.34, 0.30, 0.17);
	vec3 damp_soil = vec3(0.105, 0.078, 0.048);
	vec3 stone = vec3(0.28, 0.275, 0.245);
	vec3 base = mix(deep_grass, lush_grass, smoothstep(0.18, 0.72, mid_noise));
	base = mix(base, sun_dried_grass, smoothstep(0.48, 0.82, macro_noise) * 0.58);
	base = mix(base, damp_soil, smoothstep(0.58, 0.88, micro_noise) * 0.24);
	base = mix(base, stone, smoothstep(0.42, 0.82, slope) * 0.68);
	base *= mix(0.82, 1.13, grain);
	base *= 1.0 + elevation;
	float moss = smoothstep(0.54, 0.82, noise2(world_position.xz * 1.7 + 19.0));
	base = mix(base, base * vec3(0.78, 1.12, 0.72), moss * (1.0 - slope) * 0.24);
	ALBEDO = base;
	ROUGHNESS = 0.97;
	SPECULAR = 0.10;
}
