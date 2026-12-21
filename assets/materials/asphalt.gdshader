shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 asphalt_color : source_color = vec3(0.105, 0.115, 0.12);
uniform float grain_scale = 180.0;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 19.19);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 p = UV * grain_scale;
    float grain = hash21(floor(p));
    float fine = hash21(p * 2.7);
    float value = 0.88 + grain * 0.10 + fine * 0.035;
    ALBEDO = asphalt_color * value;
    ROUGHNESS = 0.94;
    METALLIC = 0.0;
}
