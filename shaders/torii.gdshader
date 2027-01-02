shader_type canvas_item;

uniform vec2 leader = vec2(-10000.0);
uniform vec2 companion = vec2(-10000.0);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float visibility(vec2 center) {
	float r = length((world - center) / vec2(92.0, 134.0));
	return smoothstep(0.56, 1.18, r);
}

void fragment() {
	COLOR.a *= mix(0.24, 1.0, min(visibility(leader), visibility(companion)));
}
