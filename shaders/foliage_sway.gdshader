shader_type canvas_item;
// Gentle wind sway for plants: the top of the sprite moves, the feet stay put.
// Sprites are set up with their feet at the node origin (negative y = up).

uniform float surge = 0.0;
uniform float height = 200.0;
uniform float base = 0.0; // local y of the plant's feet
uniform float strength = 6.0;
uniform float speed = 1.6;
uniform float phase = 0.0;

void vertex() {
	float up = clamp((base - VERTEX.y) / height, 0.0, 1.0);
	vec2 p = MODEL_MATRIX[3].xy;
	float gust = sin(TIME * 1.65 - p.x * 0.009 + p.y * 0.005);
	float w = 0.78 * gust + 0.42 * sin(TIME * speed + phase) + 0.35 * sin(TIME * speed * 2.3 + phase * 1.7);
	VERTEX.x += (w + surge * (2.7 + 1.25 * gust)) * strength * up * up;
}
