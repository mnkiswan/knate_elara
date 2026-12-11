shader_type canvas_item;
render_mode unshaded;

uniform float impact = 0.0;
uniform float danger = 0.0;
uniform vec2 source_direction = vec2(0.0);

void fragment() {
	vec2 position = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.51, 1.38, length(position));
	float direction = dot(normalize(position + vec2(0.0001)), source_direction);
	float side = mix(1.0, smoothstep(-0.5, 0.95, direction), length(source_direction) * 0.85);
	float warning = danger * (0.11 + sin(TIME * 3.2) * 0.035);
	COLOR = vec4(0.69, 0.04, 0.075, edge * (warning + impact * side * 0.46));
}
