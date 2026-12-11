shader_type canvas_item;
// Animated falling-water / shimmer for waterfall & ponds overlays.
uniform float speed = 0.6;
uniform float strength = 0.012;
uniform vec4 shimmer : source_color = vec4(0.85, 0.97, 1.0, 1.0);

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 40.0 + TIME * 3.0) * strength;
	uv.y -= fract(TIME * speed) * 0.0;
	vec4 c = texture(TEXTURE, uv);
	float s = smoothstep(0.92, 1.0, sin(UV.y * 90.0 - TIME * 14.0 * speed + UV.x * 12.0));
	c.rgb += shimmer.rgb * s * 0.35 * c.a;
	COLOR = c * COLOR;
}
