shader_type canvas_item;

uniform int season = 1;
uniform bool breeze = false;
uniform vec2 water_extent = vec2(0.0);
uniform sampler2D depth_map : filter_linear, repeat_disable;
varying vec2 world_position;
varying vec4 tint;

float foliage(vec3 c) {
	return smoothstep(0.025, 0.115, c.g - max(c.r * 0.95, c.b * 1.06));
}

void vertex() {
	tint = COLOR;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 painted = texture(TEXTURE, UV);
	vec2 p = world_position;
	float depth = 0.0;
	if (water_extent.x > 0.0) {
		depth = texture(depth_map, p / water_extent).r;
	}
	if (breeze && depth < 0.1) {
		float leaves = foliage(painted.rgb) * (1.0 - smoothstep(0.52, 0.84, painted.g));
		if (leaves > 0.0) {
			float gust = sin(TIME * 1.65 - p.x * 0.009 + p.y * 0.005);
			float rustle = sin(3.5 * TIME - p.x * 0.031 + sin(p.y * 0.046));
			vec2 shift = vec2(4.3 * gust + 1.6 * rustle, 1.4 * rustle + gust);
			vec4 moving = texture(TEXTURE, UV + TEXTURE_PIXEL_SIZE * shift * leaves);
			painted.rgb = mix(painted.rgb, moving.rgb, foliage(moving.rgb) * moving.a);
			painted.rgb *= 1.0 + (gust * 0.046 + rustle * 0.023) * leaves;
		}
	}
	vec3 base = painted.rgb;
	float light = dot(base, vec3(0.24, 0.62, 0.14));
	float plants = smoothstep(0.005, 0.13, base.g - max(base.r * 0.89, base.b * 1.07));
	float water = smoothstep(0.025, 0.13, base.b - base.r) *
		smoothstep(-0.03, 0.11, base.g - base.r);
	float patch = 0.5 + 0.22 * sin(world_position.x * 0.023 + sin(world_position.y * 0.015)) +
		0.22 * cos(world_position.y * 0.027 + sin(world_position.x * 0.031));
	vec3 result = base;
	if (season == 1) {
		result = mix(base, mix(vec3(0.16, 0.34, 0.16), vec3(0.68, 0.9, 0.46), light), plants * 0.57);
		vec2 flower_grid = world_position / 96.0;
		vec2 cell = floor(flower_grid);
		float seed = fract(sin(dot(cell, vec2(37.51, 91.43))) * 12341.15);
		vec2 bud = fract(flower_grid) - vec2(0.3 + seed * 0.28, 0.31 + fract(seed * 7.0) * 0.36);
		float flowers = 1.0 - smoothstep(0.028, 0.048, min(length(bud), length(bud + vec2(0.07, 0.045)) * 1.35));
		result = mix(result, mix(vec3(0.93, 0.74, 0.84), vec3(0.99, 0.88, 0.64), seed),
			flowers * step(0.52, seed) * smoothstep(0.48, 0.92, plants) * 0.66);
	} else if (season == 2) {
		result = mix(base, mix(vec3(0.09, 0.24, 0.12), vec3(0.62, 0.89, 0.35), light), plants * 0.62);
		result = mix(result, result * vec3(1.10, 1.05, 0.90), smoothstep(0.32, 0.9, light) * 0.55);
	} else if (season == 3) {
		vec3 copper = mix(vec3(0.28, 0.105, 0.07), vec3(0.92, 0.65, 0.29), light);
		vec3 gold = mix(vec3(0.34, 0.23, 0.11), vec3(0.94, 0.78, 0.36), light);
		result = mix(base, mix(copper, gold, patch), plants * 0.94);
	} else if (season == 4) {
		vec3 frost = mix(vec3(0.34, 0.47, 0.62), vec3(0.92, 0.97, 1.0), smoothstep(0.05, 0.57, light));
		float coverage = (0.20 + 0.62 * smoothstep(0.21, 0.61, light + patch * 0.18)) *
			(1.0 - water * 0.72);
		result = mix(base * vec3(0.78, 0.88, 1.03), frost, coverage * (0.64 + plants * 0.36));
	}
	if (depth > 0.08) {
		float t = TIME;
		float a = sin(p.y * 0.115 + t * 1.9 + 1.4 * sin(p.x * 0.033 - t));
		float b = sin(p.y * 0.16 - t * 2.4 + sin(p.x * 0.049 + t * 0.73));
		float wave = 0.5 * (a + b);
		float glint = smoothstep(0.87, 1.0, wave);
		float rim = (1.0 - smoothstep(0.44, 0.98, depth)) * (0.5 + 0.5 * a);
		vec3 lake = result * vec3(0.85, 0.96, 1.0) + vec3(0.025,0.048,0.055) * wave;
		lake = mix(lake, vec3(0.83, 0.99, 1.0), glint * 0.49 + rim * 0.28);
		result = mix(result, lake, smoothstep(0.08, 0.57, depth));
	}
	COLOR = vec4(result, painted.a) * tint;
}
