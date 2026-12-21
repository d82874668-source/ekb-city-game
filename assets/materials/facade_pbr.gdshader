shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D wall_texture : source_color, repeat_enable;
uniform bool has_wall_texture = true;
uniform vec4 facade_tint : source_color = vec4(0.78, 0.75, 0.68, 1.0);
uniform vec4 window_color : source_color = vec4(0.055, 0.105, 0.15, 1.0);
uniform vec4 lit_color : source_color = vec4(0.95, 0.72, 0.38, 1.0);
uniform float floors = 8.0;
uniform float columns = 6.0;

void fragment() {
    vec2 tiled_uv = UV * vec2(max(columns, 2.0), max(floors, 1.0));
    vec2 cell = fract(tiled_uv);
    vec3 wall = facade_tint.rgb;
    if (has_wall_texture) {
        vec3 tex = texture(wall_texture, UV * vec2(3.0, 3.0)).rgb;
        wall *= mix(vec3(0.82), tex * 1.35, 0.30);
    }

    float inside_window = step(0.17, cell.x) * step(cell.x, 0.83)
        * step(0.18, cell.y) * step(cell.y, 0.82);
    float frame = inside_window * (1.0 - step(0.23, cell.x) * step(cell.x, 0.77)
        * step(0.24, cell.y) * step(cell.y, 0.76));
    float glass = inside_window - frame;
    float lit = step(0.82, fract(sin(dot(floor(tiled_uv), vec2(12.9898, 78.233))) * 43758.5453));
    vec3 color = wall;
    color = mix(color, facade_tint.rgb * 0.72, frame * 0.9);
    color = mix(color, window_color.rgb, glass * (1.0 - lit * 0.22));
    color = mix(color, lit_color.rgb, glass * lit * 0.65);

    float floor_band = 1.0 - smoothstep(0.0, 0.035, min(cell.y, 1.0 - cell.y));
    color = mix(color, facade_tint.rgb * 0.70, floor_band * 0.30);

    ALBEDO = color;
    ROUGHNESS = 0.86;
    METALLIC = 0.0;
}
