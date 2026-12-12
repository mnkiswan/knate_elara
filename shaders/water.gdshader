shader_type canvas_item;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float t = TIME;
	float y = UV.y;
	float x = UV.x + 0.009 * sin(19.0*y - t*6.0) + 0.006 * sin(y*31.0 - t*9.0);
	vec4 water = texture(TEXTURE, vec2(x, y));
	float ribs = sin(74.0*x + 2.2*sin(32.0*x + t) + y*3.0);
	float flow = sin(24.0*y - 12.0*t + 4.0*sin(x*33.0));
	float strands = smoothstep(0.45, 1.0, ribs) * (0.55 + 0.45*flow);
	float froth = smoothstep(0.69, 0.94, y + 0.048*sin(43.0*x + t*5.0) + 0.035*flow);
	water.rgb = mix(water.rgb * vec3(0.8,0.96,1.0), vec3(0.9,0.99,1.0),
		clamp(0.12 + strands*0.56 + flow*0.09 + froth*0.72, 0.0, 1.0));
	// Blend the moving curtain back into the painted lip and plunge pool.
	water.a *= smoothstep(0.02, 0.18, y) * (1.0 - smoothstep(0.78, 0.98, y));
	COLOR = water * tint;
}
