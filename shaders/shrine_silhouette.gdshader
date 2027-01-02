shader_type canvas_item;

// The restored sheets share the original atlas coordinates. Use the old
// silhouette to reject the faint painted backdrop outside each object.
uniform sampler2D silhouette : filter_linear, repeat_disable;
varying vec4 tint;
void vertex() {
    tint = COLOR;
}
void fragment() {
    vec2 uv = UV;
    if (uv.y < 0.32) {
        // Sway the hanging papers from their knots and lift the rope between posts.
        vec2 p = uv / TEXTURE_PIXEL_SIZE;
        float span = fract((p.x - 190.0) / 386.0);
        float hanging = smoothstep(0.09, 0.22, min(span, 1.0-span)) * (1.0-smoothstep(320.0,327.0,p.y));
        float free_end = smoothstep(264.0, 320.0, p.y) * hanging;
        uv.x += TEXTURE_PIXEL_SIZE.x * 5.0 * free_end * sin(TIME*2.6 + floor(p.x/64.0));
        uv.y += TEXTURE_PIXEL_SIZE.y * 1.7 * sin(TIME*2.1+p.x*0.008) * hanging * sin(span*3.14159) * smoothstep(230.0,252.0,p.y);
    }
    vec4 sprite = texture(TEXTURE, uv);
    float coverage = texture(silhouette, uv).a;
    sprite.a = smoothstep(0.08, 0.86, coverage) * smoothstep(0.955, 0.982, sprite.a);
    COLOR = sprite * tint;
}
