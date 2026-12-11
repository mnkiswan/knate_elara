// gamifiedsoul, CC0 1.0. https://godotshaders.com/shader/circular-pattern-shader/

shader_type canvas_item;
render_mode unshaded;

uniform float density: hint_range(4.0, 25.0) = 10.0;
uniform vec4 color1: source_color;
uniform vec4 color2: source_color;
uniform float speed = 1.1;
uniform float progress : hint_range(0.0, 1.0) = 1.0;


void fragment() {
	float radius = length(UV - vec2(0.5));
	float bands = fract(radius * density - TIME * speed);
	float stripe = smoothstep(0.56, 0.74, bands) * (1.0 - smoothstep(0.86, 0.98, bands));
	float rim = smoothstep(0.419, 0.449, radius) * (1.0 - smoothstep(0.455, 0.48, radius));
	vec4 color = mix(color2, color1, max(stripe, rim));
	color.a *= (1.0 - smoothstep(0.47, 0.50, radius)) * progress;
	COLOR = color;
}
