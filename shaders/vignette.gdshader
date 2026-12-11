shader_type canvas_item;
// Full-screen overlay: soft vignette + subtle film grain.
uniform float vignette = 0.45;
uniform float grain = 0.025;
uniform vec4 shade : source_color = vec4(0.03, 0.0, 0.07, 1.0);

float rand(vec2 co) { return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	float d = length(uv * vec2(1.0, 0.82));
	float v = smoothstep(0.32, 0.86, d) * vignette;
	float g = (rand(SCREEN_UV * 731.0 + fract(TIME)) - 0.5) * grain;
	COLOR = vec4(shade.rgb + vec3(g), clamp(v + abs(g) * 0.6, 0.0, 1.0));
}
