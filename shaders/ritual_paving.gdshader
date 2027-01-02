shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float age;
uniform float power;
uniform float pulse;
varying vec2 floor_pixel;

void vertex() {
	floor_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Match the slight flattening and wider southern corners of the painted ring.
	vec2 p = (floor_pixel - vec2(1810.0, 2434.0)) / vec2(1.0, 0.91);
	float r = length(p);
	float diagonal = 2.0 * p.x * p.y / max(1.0, dot(p,p));
	float bend = diagonal * diagonal;
	float inner = 1125.0 + 29.0 * bend;
	float outer = 1560.0 + (p.y > 0.0 ? 52.0 : 24.0) * bend;
	float mask = smoothstep(inner, inner + 23.0, r) * (1.0 - smoothstep(outer - 25.0, outer, r));
	if (mask <= 0.0) {
		discard;
	}
	// The mortar is darker than the stone faces. Reuse its exact irregular silhouette.
	float gap = 1.0 - smoothstep(0.255, 0.36, texture(TEXTURE, UV).g);
	float t = age - 1.2 - (r - inner) * 0.0022 - 0.45 * (1.0 - bend);
	float wave = pow(max(0.0, cos(2.65 * t)), 5.0) * pulse;
	vec3 hue = mix(vec3(0.63, 0.28, 1.0), vec3(0.38, 0.83, 1.0), 0.78 * wave);
	float light = (0.78 + 0.52 * wave) * smoothstep(-0.18, 0.14, t);
	COLOR = vec4(hue, mask * power * light * (gap + 0.06));
}
