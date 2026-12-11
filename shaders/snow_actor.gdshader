shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform float tint = 0.0;
uniform float dissolve = 0.0;
uniform vec4 edge_color : source_color = vec4(0.75, 0.45, 1.0, 1.0);
uniform sampler2D noise_tex : repeat_enable;
uniform float phase = 0.0;
uniform int pose = 0;
uniform int activity = 0;
uniform float side = 0.0;
uniform bool quadruped = false;
varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

void fragment() {
	float beat = sin(phase * TAU);
	float balance = mix(-1.0, 1.0, smoothstep(0.45, 0.55, UV.x));
	float limbs = smoothstep(quadruped ? 0.63 : 0.70, 0.94, UV.y);
	float shoulders = smoothstep(0.46, 0.75, UV.y) * (1.0 - smoothstep(0.78, 0.91, UV.y));
	float outer = smoothstep(0.07, 0.37, abs(UV.x - 0.5));
	float upper = 1.0 - smoothstep(0.45, 0.83, UV.y);
	float facing = side == 0.0 ? 1.0 : side;
	vec2 uv = UV;
	if (pose == 1 || pose == 2) {
		// The feet and upper extremities travel in opposite directions.
		float stride = pose == 2 ? 1.0 : 0.68;
		uv.x -= facing * beat * balance * (0.077 * limbs - 0.061 * shoulders * outer) * stride;
		uv.y += max(0.0, beat * balance) * limbs * 0.071 * stride;
		uv.x += beat * upper * 0.012;
	} else if (pose == 3) {
		float work = activity == 1 ? pow(abs(beat), 0.52) : abs(beat);
		float reach = activity == 1 ? 0.12 : (activity == 4 ? 0.098 : (activity == 2 ? 0.087 : 0.052));
		uv.x -= facing * work * (outer * shoulders * reach + upper * 0.022);
		uv.y += work * (outer * shoulders * (activity == 4 ? 0.124 : (activity == 3 ? 0.047 : 0.078)) - upper * 0.023);
	} else if (pose == 4) {
		uv.y -= beat * upper * 0.025;
		uv.x -= beat * shoulders * outer * 0.034;
	} else if (pose == 5) {
		uv.y -= upper * 0.042;
		uv.x += upper * facing * (0.027 + beat * 0.009);
	} else if (pose == 6) {
		uv.x += upper * facing * sin(phase * PI) * 0.053;
		uv.y += upper * sin(phase * PI) * 0.032;
	} else if (pose == 7) {
		float sweep = sin(phase * PI);
		uv.x -= facing * sweep * (upper * 0.075 + shoulders * 0.096);
		uv.y += sweep * shoulders * outer * 0.068;
	} else if (pose == 8) {
		uv.y += sin(phase * PI) * shoulders * outer * 0.082;
		uv.x -= beat * outer * shoulders * 0.091;
	} else if (pose == 9 || pose == 10) {
		uv.y -= upper * (pose == 9 ? 0.077 : phase * 0.14);
	} else if (pose == 11) {
		uv.x -= facing * upper * 0.037;
		uv.y -= upper * (0.045 + beat * 0.021);
	} else {
		uv.x += upper * beat * 0.009;
		uv.y += upper * beat * 0.012;
	}
	vec4 c = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0))) * vertex_tint;
	c.a *= step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	c.rgb = mix(c.rgb, c.rgb * tint_color.rgb, tint);
	c.rgb = mix(c.rgb, flash_color.rgb, flash * step(0.01, c.a));
	if (dissolve > 0.0) {
		float n = texture(noise_tex, SCREEN_UV * 3.0).r;
		float d = dissolve * 1.08;
		if (n < d - 0.04) {
			discard;
		}
		c.rgb = mix(edge_color.rgb * 2.2, c.rgb, smoothstep(d - 0.04, d + 0.06, n));
	}
	COLOR = c;
}
