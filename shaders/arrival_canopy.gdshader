shader_type canvas_item;

// Restrict canopy flutter to leaf clusters. Cloud banks drift much more slowly.
varying vec4 lighting;
uniform sampler2D clear_day : source_color, filter_linear, repeat_disable;
uniform float clock;
uniform float flash_strength = 1.0;
uniform float gust;
uniform float wind_cut;

void vertex() {
	lighting = COLOR;
}

void fragment() {
	vec3 paint = texture(TEXTURE, UV).rgb;
	float leaves = smoothstep(0.008, 0.05, paint.g - paint.r) * (1.0 - smoothstep(0.0, 0.055, paint.b - paint.g));
	float cloud = smoothstep(0.28, 0.66, paint.b) * (1.0 - smoothstep(0.25, 0.46, length(UV - 0.5)));
	float phase = (clock + wind_cut) * 3.5 - UV.x * 12.0 + UV.y * 6.0;
	float sway = sin(phase) + 0.35 * sin(phase * 2.7 + UV.y * 62.0);
	float weather = smoothstep(3.2, 10.0, clock + 1.8 * smoothstep(0.0, 5.0, wind_cut) * (1.0 - smoothstep(6.0,10.0,clock)));
	vec2 shift = vec2(-0.0013 * clock, 0.0) * cloud;
	shift += vec2(0.0025, 0.0009) * sway * leaves * (1.0 + gust);
	vec3 fair = texture(clear_day, UV + shift * leaves * weather).rgb;
	vec3 storm = texture(TEXTURE, UV + shift).rgb;
	// A broken cloud front crosses left to right. Let the canopy darken in its wake.
	float field = UV.x + 0.19 * UV.y + 0.12 * sin(13.0 * UV.y + clock)
		+ 0.04 * sin(31.0 * UV.y - clock) + 0.28 * storm.b;
	float front = smoothstep(field - 0.22, field + 0.22, weather * 2.2 - 0.35);
	float flash = 0.19 * exp(-abs(clock - 6.38) * 9.0) + 0.31 * exp(-abs(clock - 9.76) * 12.0);
	vec3 color = mix(fair, storm, front);
	vec2 bolt = UV - vec2(0.5,0.42);
	float crack = abs(bolt.x - 0.43 * bolt.y + 0.016*sin(75.0*bolt.y) + 0.005*sin(193.0*bolt.y));
	float spark = exp(-abs(clock-11.57)*11.0) * (1.0-smoothstep(0.0,0.37,abs(bolt.y)));
	color += flash_strength*spark*vec3(0.82,0.48,1.0)*(exp(-crack*250.0)+0.55*exp(-crack*28.0));
	COLOR = vec4(color + flash_strength * flash * vec3(0.64, 0.81, 1.0) * (0.28 + cloud), 1.0) * lighting;
}
