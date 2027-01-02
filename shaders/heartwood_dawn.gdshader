shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0);

void fragment() {
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.18, 0.73, length(p));
	float veil = 1.0 - smoothstep(0.46, 1.0, progress);
	float shade = 0.24 + edge * 0.48 + 0.29 * exp(-dot(p * vec2(3.0, 5.0), p * vec2(3.0, 5.0)));
	COLOR = vec4(0.045, 0.055, 0.135, shade * veil * smoothstep(0.0, 0.24, progress));
}
