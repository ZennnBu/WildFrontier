shader_type sky;

uniform vec3 day_top : source_color = vec3(0.28, 0.53, 0.82);
uniform vec3 day_horizon : source_color = vec3(0.92, 0.83, 0.70);
uniform vec3 sunset_top : source_color = vec3(0.34, 0.30, 0.52);
uniform vec3 sunset_horizon : source_color = vec3(1.0, 0.55, 0.30);
uniform vec3 night_top : source_color = vec3(0.008, 0.014, 0.055);
uniform vec3 night_horizon : source_color = vec3(0.035, 0.075, 0.16);
uniform float aurora_strength : hint_range(0.0, 2.0) = 1.0;
uniform float cloud_strength : hint_range(0.0, 1.0) = 0.28;

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
    vec3 dir = normalize(EYEDIR);
    float h = clamp(dir.y * 0.5 + 0.5, 0.0, 1.0);
    float sun_height = LIGHT0_DIRECTION.y;
    float day = smoothstep(-0.10, 0.18, sun_height);
    float twilight = 1.0 - smoothstep(0.02, 0.42, abs(sun_height));

    vec3 day_color = mix(day_horizon, day_top, pow(h, 0.62));
    vec3 sunset_color = mix(sunset_horizon, sunset_top, pow(h, 0.72));
    vec3 night_color = mix(night_horizon, night_top, pow(h, 0.58));
    vec3 color = mix(night_color, day_color, day);
    color = mix(color, sunset_color, twilight * (1.0 - day) * 0.92);

    float sun_disc = pow(max(dot(dir, normalize(LIGHT0_DIRECTION)), 0.0), 850.0);
    float sun_halo = pow(max(dot(dir, normalize(LIGHT0_DIRECTION)), 0.0), 18.0);
    color += vec3(1.0, 0.64, 0.34) * sun_halo * twilight * 0.34;
    color += vec3(1.0, 0.88, 0.66) * sun_disc * (0.75 + day * 0.6);

    vec2 cloud_uv = dir.xz / max(abs(dir.y) + 0.22, 0.22);
    float cloud = noise2(cloud_uv * 5.0 + vec2(TIME * 0.006, TIME * 0.002));
    cloud = smoothstep(0.57, 0.78, cloud) * smoothstep(-0.08, 0.32, dir.y);
    color = mix(color, mix(vec3(0.34, 0.39, 0.54), vec3(1.0, 0.78, 0.65), twilight), cloud * cloud_strength * (0.35 + day * 0.65));

    float night = 1.0 - smoothstep(-0.12, 0.12, sun_height);
    float star_field = hash21(floor(dir.xz * 850.0 + dir.y * 430.0));
    float stars = step(0.9975, star_field) * smoothstep(0.12, 0.62, dir.y) * night;
    color += vec3(0.68, 0.82, 1.0) * stars * 1.5;

    float band = sin(dir.x * 10.0 + sin(dir.z * 7.0 + TIME * 0.11) * 1.8 + TIME * 0.08);
    float curtain = smoothstep(0.20, 0.88, band) * smoothstep(0.05, 0.38, dir.y) * (1.0 - smoothstep(0.55, 0.88, dir.y));
    float aurora_noise = noise2(vec2(dir.x * 13.0 + TIME * 0.025, dir.z * 5.0));
    vec3 aurora = mix(vec3(0.12, 0.95, 0.72), vec3(0.48, 0.24, 1.0), smoothstep(0.25, 0.82, aurora_noise));
    color += aurora * curtain * night * aurora_strength * 0.52;

    COLOR = color;
}
