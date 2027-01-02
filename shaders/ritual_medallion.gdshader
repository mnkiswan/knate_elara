shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 center;
uniform float age;
uniform float power;
uniform float pulse;

void fragment() {
	// The painted stone is an ellipse on the middle basement tile.
	vec2 p = (UV / TEXTURE_PIXEL_SIZE - center) / vec2(244.0, 207.0);
	float r = length(p);
	float ink = (1.0 - smoothstep(0.10, 0.41, texture(TEXTURE, UV).g))
		* (1.0 - smoothstep(1.0, 1.025, r));
	float lit = smoothstep(-0.25, 0.06, age - r * 0.52);
	float wave = fract(age * 2.65 / TAU) * 2.4;
	float ripple = exp(-24.0 * abs(r - wave)) * (1.0 - smoothstep(1.08, 1.9, r));
	float halo = exp(-6.0 * abs(r - 0.78)) + 0.75 * exp(-3.0 * r);
	float sweep = 0.5 + 0.5 * cos(2.0 * atan(p.y, p.x + 0.0001) - age * 2.65);
	vec3 violet = vec3(0.58, 0.24, 1.0);
	vec3 core = mix(vec3(0.84, 0.49, 1.0), vec3(0.46, 0.92, 1.0), sweep);
	// Keep the thin engraving luminous even at the start of the defense.
	float intensity = min(1.0, power * 2.18);
	vec3 light = (core + 0.14 + pulse * 0.18) * ink * lit * intensity;
	light += power * (violet * halo * (0.28 + pulse * 0.17) + core * ripple * 0.48);
	COLOR = vec4(light, 1.0);
}
