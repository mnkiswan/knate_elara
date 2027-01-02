shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float age;
uniform float intensity;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float pulse = 0.5 + 0.5 * sin(age * 3.5);
	// Each crest carries two finer ripples. The leading edge grows from the seal.
	float d = fract(r * 2.85 - age * 0.61 + 0.008 * sin(a * 8.0 + age));
	float trail = 1.0 - smoothstep(0.0, 0.30, d);
	float crest = 1.0 - smoothstep(0.001, 0.011, min(d, 1.0 - d));
	float lace = 1.0 - smoothstep(0.001, 0.005, abs(d - 0.045));
	float falloff = (1.0 - smoothstep(0.42, 1.0, r)) * smoothstep(0.065, 0.135, r);
	falloff *= 1.0 - smoothstep(age * 0.214, age * 0.214 + 0.04, r);
	float bands = (crest + 0.48 * lace) * (0.72 + 0.28 * sin(12.0 * a - age)) + 0.31 * trail;
	float rays = pow(max(0.0, cos(12.0 * a + 0.55 * sin(age + r * 6.0))), 14.0);
	float core = exp(-r * 7.0) * (0.40 + 0.17 * pulse + 0.45 * rays);
	vec3 light = vec3(0.46, 0.19, 1.0) * core + vec3(0.49, 0.79, 1.0) * bands * falloff;
	COLOR = vec4(light, intensity);
}
