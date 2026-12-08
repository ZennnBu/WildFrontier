shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float rain_wetness : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ground_base : source_color = vec3(0.52, 0.62, 0.70);
uniform vec3 ground_accent : source_color = vec3(0.84, 0.90, 0.96);
uniform float detail_scale : hint_range(4.0, 48.0) = 18.0;
uniform float texture_tiling : hint_range(1.0, 16.0) = 5.5;
uniform float texture_blend : hint_range(0.0, 1.0) = 0.34;
uniform float micro_detail : hint_range(0.0, 0.35) = 0.12;
uniform sampler2D ground_texture : source_color;
uniform bool use_ground_texture = false;
uniform sampler2D ground_texture_secondary : source_color;
uniform bool use_ground_texture_secondary = false;
uniform float secondary_texture_blend : hint_range(0.0, 0.5) = 0.16;
uniform sampler2D ground_roughness_texture;
uniform sampler2D ground_normal_texture;
uniform bool use_ground_pbr = false;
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
void fragment() {
    vec2 uv = UV * texture_tiling;
    float broad = noise2(UV * 7.0);
    float medium = noise2(UV * detail_scale);
    float fine = noise2(UV * detail_scale * 4.0);
    float fleck = hash21(floor(UV * 420.0));
    float blend = clamp(broad * 0.48 + medium * 0.34 + fine * 0.12 + fleck * 0.06, 0.0, 1.0);
    vec3 procedural_color = mix(ground_base, ground_accent, blend);
    procedural_color *= 1.0 + (fine - 0.5) * micro_detail;
    float frost_noise = noise2(UV * 58.0 + vec2(4.2, 9.1));
    float frost = smoothstep(0.72, 0.93, frost_noise);
    float grit = smoothstep(0.982, 0.998, hash21(floor(UV * 350.0)));
    procedural_color = mix(procedural_color, vec3(0.90, 0.95, 1.0), frost * 0.16);
    procedural_color = mix(procedural_color, vec3(0.34, 0.43, 0.50), grit * 0.16);
    if (use_ground_texture) {
        vec3 imported_color = texture(ground_texture, uv).rgb;
        procedural_color = mix(procedural_color, imported_color * mix(ground_base, vec3(1.0), 0.48), texture_blend);
    }
    if (use_ground_texture_secondary) {
        vec3 detail_color = texture(ground_texture_secondary, uv * 1.73 + vec2(0.17, 0.31)).rgb;
        procedural_color = mix(procedural_color, procedural_color * mix(vec3(0.72), detail_color * 1.25, 0.58), secondary_texture_blend);
    }
    ALBEDO = procedural_color;
    if (use_ground_pbr) {
        ROUGHNESS = clamp(texture(ground_roughness_texture, uv).r, 0.55, 1.0);
        NORMAL_MAP = texture(ground_normal_texture, uv).rgb;
        NORMAL_MAP_DEPTH = 0.42;
    } else {
        ROUGHNESS = 0.94;
    }
    SPECULAR = 0.16;
    ALBEDO *= mix(vec3(1.0), vec3(0.58, 0.65, 0.70), rain_wetness * 0.32);
    ROUGHNESS = mix(ROUGHNESS, 0.30, rain_wetness * 0.72);
    SPECULAR = mix(SPECULAR, 0.48, rain_wetness * 0.78);
}
