shader_type canvas_item;

uniform int season = 1;
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 painted = COLOR;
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
	COLOR = vec4(result, painted.a);
}
