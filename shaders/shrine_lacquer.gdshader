shader_type canvas_item;

// Smooth small chips in the red lacquer while preserving the ink and gold trim.
varying vec4 paint;
void vertex() {
    paint = COLOR;
}
void fragment() {
    vec4 base = texture(TEXTURE, UV);
    vec3 sum = vec3(0.0);
    float wood = 0.0;
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 0.785398;
        vec4 s = texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE * 6.0);
        float red = step(s.g * 1.24 + 0.025, s.r) * step(s.g * 0.73, s.b) * s.a;
        wood += red;
        sum += red * s.rgb;
    }
    vec3 clean = sum / max(wood, 1.0);
    clean = vec3(1.08, 0.48, 0.38) * clean.r;
    float mask = smoothstep(2.0, 4.5, wood) * smoothstep(0.05, 0.18, base.r);
    COLOR = vec4(mix(base.rgb, clean, mask), base.a) * paint;
}
