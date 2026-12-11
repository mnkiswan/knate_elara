shader_type canvas_item;
// Shared actor shader: hit flash, tint, outline-free dissolve for deaths/summons.
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(0.75, 0.45, 1.0, 1.0);
uniform sampler2D noise_tex : repeat_enable;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, c.rgb * tint_color.rgb, tint);
	c.rgb = mix(c.rgb, flash_color.rgb, flash * step(0.01, c.a));
	if (dissolve > 0.0) {
		float n = texture(noise_tex, SCREEN_UV * 3.0).r;
		float d = dissolve * 1.08;
		if (n < d - 0.04) {
			discard;
		}
		float e = smoothstep(d - 0.04, d + 0.06, n);
		c.rgb = mix(edge_color.rgb * 2.2, c.rgb, e);
	}
	COLOR = c;
}
