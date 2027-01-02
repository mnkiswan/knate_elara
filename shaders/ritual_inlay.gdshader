shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age;
uniform float power;

void fragment() {
	// Sample the original painted inlay at three widths for a crisp core and soft spill.
	float line = texture(TEXTURE, UV).a;
	float near_glow = textureLod(TEXTURE, UV, 4.0).a;
	float bloom = textureLod(TEXTURE, UV, 6.0).a;
	vec2 p = (UV - vec2(0.5, 0.455)) * vec2(2254.0, 2380.0);
	float r = length(p);
	float a = atan(abs(p.y), abs(p.x) + 0.001);
	// The diagonal fronts split at the two rings and race around both sides.
	float branch = abs(a - 0.69);
	float arrival = max(0.0, (r - 150.0) * 0.00112) + branch * 0.82;
	float t = age - arrival;
	float front = smoothstep(-0.14, 0.08, t);
	float crest = exp(-9.0 * abs(t - 0.12));
	float echo = pow(max(0.0, cos(t * 2.65 - 0.34)), 8.0);
	float glow = (0.38 + 0.32 * echo + 0.84 * crest) * front;
	vec3 hue = mix(vec3(0.58, 0.23, 1.0), vec3(0.38, 0.90, 1.0), max(crest, echo));
	vec3 light = (hue + vec3(0.40)) * line + hue * (0.44 * near_glow + 1.08 * bloom);
	// Keep the light behind the raised stone and off the cut edges of the atlas.
	vec2 edge = min(UV, 1.0 - UV);
	float mask = smoothstep(155.0, 200.0, r) * smoothstep(0.0, 0.015, min(edge.x, edge.y));
	// The four carved discs have independent charge states.
	vec2 pixel = UV * vec2(2254.0, 2067.0);
	float vertical = min(distance(pixel, vec2(1126., 532.5)), distance(pixel, vec2(1126., 1357.5)));
	float horizontal = distance(vec2(abs(pixel.x - 1126.), pixel.y), vec2(470., 976.5));
	mask *= smoothstep(123., 134., min(vertical, horizontal));
	COLOR = vec4(light, glow * mask * power);
}
