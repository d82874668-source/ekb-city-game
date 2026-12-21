shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 facade_color : source_color = vec3(0.62, 0.59, 0.53);
uniform vec3 window_color : source_color = vec3(0.10, 0.17, 0.22);
uniform float floors = 5.0;
uniform float columns = 5.0;
uniform float roughness_value = 0.82;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 grid = vec2(columns, floors);
    vec2 cell = fract(UV * grid);
    vec2 cell_id = floor(UV * grid);
    float margin_x = smoothstep(0.08, 0.13, cell.x) * (1.0 - smoothstep(0.87, 0.92, cell.x));
    float margin_y = smoothstep(0.10, 0.16, cell.y) * (1.0 - smoothstep(0.84, 0.90, cell.y));
    float window_mask = margin_x * margin_y;
    float variation = hash21(cell_id) * 0.12;
    vec3 wall = facade_color * (0.88 + variation);
    vec3 glass = window_color * (0.75 + hash21(cell_id + 7.1) * 0.5);
    float lit_window = step(0.86, hash21(cell_id + 19.7));
    glass = mix(glass, vec3(0.72, 0.62, 0.40), lit_window * 0.18);
    ALBEDO = mix(wall, glass, window_mask * 0.88);
    ROUGHNESS = mix(roughness_value, 0.28, window_mask);
    METALLIC = 0.0;
}
