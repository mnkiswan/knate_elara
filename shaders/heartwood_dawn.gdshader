shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0);

void fragment() {
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.18, 0.73, length(p));
	float veil = 1.0 - smoothstep(0.46, 1.0, progress);
	float shade = 0.24 + edge * 0.48 + 0.29 * exp(-dot(p * vec2(3.0, 5.0), p * vec2(3.0, 5.0)));
	// Slivers of sunlight widen as they pass through the canopy.
	float u = (UV.x + UV.y * 0.48) / (1.0 + UV.y * 0.15) - progress * 0.12;
	float band = sin(u * 34.0) + 0.55 * sin(u * 76.0 + progress) + 0.35 * sin(u * 168.0);
	float rays = smoothstep(0.15, 1.85, band) * pow(1.0 - UV.y, 1.65);
	float light = rays * 0.38 + 0.36 * exp(-length(UV - vec2(0.68, 0.0)) * 4.0);
	COLOR = vec4(mix(vec3(0.018, 0.09, 0.094), vec3(1.0, 0.91, 0.56), light), shade * veil);
}
