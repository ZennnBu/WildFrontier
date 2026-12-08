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
	float broad = fbm(world_position.xz * 0.075);
	float medium = fbm(world_position.xz * 0.72);
	float fine = noise2(world_position.xz * 5.5);
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	vec3 lush = vec3(0.105, 0.235, 0.085);
	vec3 dry = vec3(0.31, 0.265, 0.16);
	vec3 soil = vec3(0.20, 0.155, 0.095);
	vec3 base = mix(lush, dry, smoothstep(0.34, 0.72, broad));
	base = mix(base, soil, smoothstep(0.50, 0.88, medium) * 0.24);
	base *= mix(0.84, 1.16, fine);
	base = mix(base, vec3(0.27, 0.255, 0.22), smoothstep(0.38, 0.82, slope) * 0.42);
	base *= mix(0.92, 1.06, clamp(COLOR.g * 1.5, 0.0, 1.0));
	ALBEDO = base;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
