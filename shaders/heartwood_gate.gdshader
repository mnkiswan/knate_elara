shader_type canvas_item;
render_mode unshaded;

uniform float age;
uniform float flare;
uniform vec2 window_center = vec2(0.47, 0.195);
uniform float window_radius = 0.19;

void fragment() {
	vec2 p = (UV - 0.5) * 2.85;
	float a = atan(p.y, p.x + 0.00001);
	float r = length(p);
	float twist = a + 1.8 * r - age * 0.7;
	float wave = sin(5.0 * twist) + 0.5 * sin(9.0 * a + age * 2.4);
	float edge = r + 0.012 * wave;
	vec2 view = window_center + p * window_radius * (0.78 + r*r*0.27);
	view += 0.006 * vec2(sin(p.y*13.0+age),cos(3.0*twist)) * r;
	vec3 forest = texture(TEXTURE, view).rgb;
	vec3 ink = vec3(0.095,0.036,0.16);
	vec3 gold = vec3(1.0,0.81,0.43);
	vec3 pearl = vec3(0.79,1.0,0.98);
	vec3 violet = vec3(0.54,0.23,0.91);
	vec3 col = mix(forest * vec3(1.04,1.28,1.24),violet,smoothstep(0.5,1.0,edge));
	float spiral = smoothstep(0.62,0.96,edge) * smoothstep(0.0,0.22,sin(24.0*edge - age*3.0 + 4.0*a));
	col += vec3(0.36,0.75,0.9)*spiral;
	col = mix(col,pearl,smoothstep(0.89,0.985,edge));
	col = mix(col,ink,smoothstep(0.98,0.999,r));
	// Revolving gold filigree and the four cardinal points of the floor seal.
	float band = abs(r - 1.05);
	float braid = abs(r - 1.05 - 0.023*sin(a*24.0 + age*2.0));
	col = mix(col,violet,1.0-smoothstep(0.042,0.054,band));
	col = mix(col,gold,1.0-smoothstep(0.005,0.014,braid));
	col = mix(col,gold,1.0-smoothstep(0.004,0.012,abs(band-0.048)));
	float alpha = 1.0 - smoothstep(1.11,1.123,r);
	float diamond = abs(r-1.05) + 0.43*abs(sin(2.0*a));
	float gem = 1.0-smoothstep(0.123,0.135,diamond);
	col = mix(col,ink,gem);
	col = mix(col,gold,1.0-smoothstep(0.095,0.11,diamond));
	col = mix(col,pearl,1.0-smoothstep(0.045,0.06,diamond));
	alpha = max(alpha,gem);
	float rim = exp(-9.0*abs(r-1.06));
	col += vec3(0.36,0.12,0.5)*rim;
	col = mix(col,pearl,flare);
	COLOR = vec4(col,max(alpha,rim*0.8)) * COLOR.a;
}
