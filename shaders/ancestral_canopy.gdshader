shader_type canvas_item;

// Keep the original river along the southwest edge and below the clearing.


varying vec4 tint;
void vertex() { tint = COLOR; }

uniform float gale = 0.0;

void fragment() {
	vec2 p = UV * vec2(4096.0, 2880.0);

	float south = smoothstep(2670.0, 2875.0, p.y);
	float shore = smoothstep(2020.0, 2280.0, p.y) * (1.0 - smoothstep(150.0, 510.0, p.x));
	float canopy = 1.0 - smoothstep(0.02, 0.15, UV.y) + smoothstep(0.8, 0.96, UV.y);
	float gust = sin(TIME * 1.7 + UV.x * 22.0 + UV.y * 13.0) + 0.4 * sin(TIME * 3.3 + UV.x * 50.0);
	float sway = canopy * gust * (0.00035 + gale * 0.0012);
	COLOR.rgb = texture(TEXTURE, clamp(UV + vec2(sway, 0.2 * sway), vec2(0.0), vec2(1.0))).rgb * tint.rgb;
	COLOR.a *= 1.0 - max(south, shore);
}
