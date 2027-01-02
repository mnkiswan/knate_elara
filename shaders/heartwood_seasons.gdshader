shader_type canvas_item;

uniform vec4 crown = vec4(0.0); // atlas pixels: left, top, width, leafy height
uniform float surge = 0.0;
uniform float gale = 0.0;
uniform bool hedge = false;
uniform bool painted_crowns = false;
uniform sampler2D canopy_mask : filter_linear, repeat_disable;
uniform vec2 water_extent = vec2(0.0);
uniform sampler2D depth_map : filter_linear, repeat_disable;
varying vec2 world_position;
varying vec4 tint;

float foliage(vec3 c) {
	return smoothstep(0.025, 0.115, c.g - max(c.r * 0.95, c.b * 1.06));
}

// Carry the dark ink outline along with the leaf silhouette.
float leaf_or_outline(vec4 c) {
	float ink = 1.0 - smoothstep(0.05, 0.14, max(max(c.r, c.g), c.b));
	return mix(1.0, max(foliage(c.rgb), ink), c.a);
}

void vertex() {
	tint = COLOR;
	if (hedge) {
		// Bend around the foot line. Nearby crowns catch the same wave in sequence.
		vec2 root = MODEL_MATRIX[3].xy;
		float phase = TIME * 2.65 - root.x * 0.0036 + root.y * 0.0014;
		float sway = sin(phase) + 0.34 * sin(phase * 2.3 + root.y * 0.013);
		float bend = 3.0 + 3.6 * sway + surge * (10.0 + 3.4 * sway);
		VERTEX.x -= VERTEX.y * bend / 225.0;
	}
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 painted = texture(TEXTURE, UV);
	vec2 p = world_position;
	float depth = 0.0;
	if (water_extent.x > 0.0) {
		depth = texture(depth_map, p / water_extent).r;
	}
	// World coordinates carry the same gust through adjacent trees and tile seams.
	float weight = 0.0;
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	if (painted_crowns) {
		weight = texture(canopy_mask, UV).r;
	} else if (crown.w > 0.0) {
		float down = (pixel.y - crown.y) / crown.w;
		vec2 edge = min(pixel - crown.xy, crown.xy + crown.zw - pixel);
		weight = (1.0 - smoothstep(0.22, 1.0, down)) * smoothstep(0.0, 19.0, min(edge.x, edge.y));
	}
	if (weight > 0.0 && depth < 0.01) {
		float gust = sin(TIME * (1.48 + gale * 1.25) - p.x * 0.005 + p.y * 0.002);
		float ripple = sin(TIME * 2.1 - p.x * 0.016 + p.y * 0.012 + gust);
		float rustle = sin(TIME * 3.7 - p.x * 0.047 + p.y * 0.031 + ripple);
		vec2 offset = vec2(6.0 * gust + 2.5 * ripple + rustle, 1.6 * ripple + rustle);
		offset.x += gale * (6.0 * gust + 3.5 * ripple - 8.0);
		// Push the leaves downwind while the roots stay fixed.
		offset += surge * vec2(-14.0 + 5.0 * ripple + 3.0 * rustle, -3.0 + 2.0 * gust);
		if (hedge) {
			offset *= 0.38;
		}
		float green = foliage(painted.rgb);
		if (painted_crowns) {
			// Only sample within the masked leaves. Never drag bark or grass along.
			vec2 sample_uv = UV + TEXTURE_PIXEL_SIZE * offset * weight * green;
			vec4 moving = texture(TEXTURE, sample_uv);
			float inside = texture(canopy_mask, sample_uv).r * foliage(moving.rgb);
			painted.rgb = mix(painted.rgb, moving.rgb, inside * green * weight);
		} else {
			// Allow the silhouette to move into transparent padding, never adjacent atlas art.
			vec2 q = clamp(pixel + offset * weight * min(1.0, crown.z / 520.0),
				crown.xy + vec2(0.5), crown.xy + crown.zw - vec2(0.5));
			vec4 moving = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE);
			painted = mix(painted, moving, leaf_or_outline(painted) * leaf_or_outline(moving));
		}
		// A faint passing highlight keeps even flat areas of the crown alive.
		painted.rgb *= 1.0 + weight * foliage(painted.rgb) * ((0.034 + surge * 0.075) * ripple + 0.018 * rustle);
	}
	vec3 result = painted.rgb;
	if (depth > 0.08) {
		float t = TIME;
		float a = sin(p.y * 0.115 + t * 1.9 + 1.4 * sin(p.x * 0.033 - t));
		float b = sin(p.y * 0.16 - t * 2.4 + sin(p.x * 0.049 + t * 0.73));
		float wave = 0.5 * (a + b);
		float glint = smoothstep(0.87, 1.0, wave);
		float rim = (1.0 - smoothstep(0.44, 0.98, depth)) * (0.5 + 0.5 * a);
		vec3 lake = result * vec3(0.85, 0.96, 1.0) + vec3(0.025,0.048,0.055) * wave;
		lake = mix(lake, vec3(0.83, 0.99, 1.0), glint * 0.49 + rim * 0.28);
		float chop = sin(p.y * 0.31 + 2.7 * sin(p.x * 0.022 - t * 6.0) - t * 4.0);
		lake += vec3(0.28, 0.36, 0.42) * surge * smoothstep(0.64, 1.0, 0.5 * (chop + a));
		result = mix(result, lake, smoothstep(0.08, 0.57, depth));
	}
	COLOR = vec4(result, painted.a) * tint;
}
