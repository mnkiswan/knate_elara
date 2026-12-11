shader_type canvas_item;
// Swirling necromantic portal / magic circle glow.
uniform vec4 color_a : source_color = vec4(0.55, 0.2, 1.0, 1.0);
uniform vec4 color_b : source_color = vec4(0.1, 0.9, 1.0, 1.0);
uniform float intensity = 1.0;
uniform float spin = 1.5;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = sin(a * 6.0 + r * 14.0 - TIME * spin * 4.0) * 0.5 + 0.5;
	float ring = smoothstep(1.0, 0.85, r) * smoothstep(0.0, 0.6, r);
	float core = smoothstep(0.55, 0.0, r);
	vec3 col = mix(color_a.rgb, color_b.rgb, swirl);
	float alpha = (ring * (0.35 + swirl * 0.65) + core * 0.9) * intensity;
	COLOR = vec4(col * (1.0 + core * 1.5), clamp(alpha, 0.0, 1.0));
}
