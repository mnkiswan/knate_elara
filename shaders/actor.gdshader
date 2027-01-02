shader_type canvas_item;
// Shared actor shader: hit flash, tint, outline-free dissolve for deaths/summons.
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(0.75, 0.45, 1.0, 1.0);
uniform sampler2D noise_tex : repeat_enable;

// Storm parameters are set only for upright outdoor party sprites.
// Frame bounds are in atlas pixels. Expand the quad for flying hair and hems.
uniform vec4 wind_frame;
uniform vec4 wind_pose; // gust, phase, facing (-1 left, 1 right, 2 back), Elara
uniform bool hero = false;
uniform sampler2D previous_sheet : source_color, repeat_disable;
uniform float previous_weight = 0.0;
uniform vec4 previous_rect;
uniform vec4 previous_wind;
uniform vec2 previous_shift;
uniform vec4 blend_rect;
uniform vec4 blend_padding;
uniform vec2 head_motion;
uniform float foot_line;
varying vec4 vertex_tint;
varying vec2 wind_pixel;

void vertex() {
	vertex_tint = COLOR;
	wind_pixel = UV / TEXTURE_PIXEL_SIZE;
	if (wind_pose.x > 0.0 || previous_weight > 0.0) {
		vec4 rect = previous_weight > 0.0 ? blend_rect : wind_frame;
		vec2 corner = sign(wind_pixel - rect.xy - rect.zw * .5);
		vec2 extent = wind_pose.x > 0.0 ? vec2(28.0, 12.0) : vec2(0.0);
		if (previous_weight > 0.0) {
			extent = max(extent, mix(blend_padding.xy, blend_padding.zw, step(vec2(0.0), corner)));
		}
		vec2 padding = corner * extent;
		VERTEX += padding;
		wind_pixel += padding;
	}
}

vec2 wind_source(vec2 pixel, vec4 rect, vec4 pose) {
	vec2 p = (pixel - rect.xy) / rect.zw;
	float g = max(pose.x, 0.0);
	float phase = pose.y;
	float side = abs(pose.z) == 1.0 ? pose.z : 0.0;
	float back = step(1.5, pose.z);
	float elara = pose.w;
	float flutter = sin(phase - 7.0*p.y + 2.0*p.x);
	float flick = sin(phase*1.71 + p.x*5.0 + p.y*3.0);
	// Brace at the ankles, lower the shoulders, keep the face rigid.
	float upper = 1.0 - smoothstep(.40, .97, p.y);
	vec2 shift = vec2(-9.0 + 1.45*sin(phase*.41), 4.5) * upper;
	float crown = 1.0 - smoothstep(.06, .32, p.y);
	shift += crown * vec2(4.0 + 2.5*flutter, 1.7*flick);
	float edge = smoothstep(.12, .40, abs(p.x-.5));
	float loose = smoothstep(.32, .79, p.y);
	float tail = mix(edge, smoothstep(.02, .30, (.5-p.x)*side), abs(side));
	tail = mix(tail, 1.0, back) * loose;
	// Keep Knate's blade and boots out of the moving fabric.
	float hem = smoothstep(.54,.86,p.y) * (1.0-smoothstep(.84,.97,p.y));
	float coat = hem * edge * (1.0 - back*smoothstep(.42,.69,p.x));
	shift += mix(coat, tail, elara) * vec2(10.0 + 4.5*flutter, -3.5 + 3.0*flick);
	vec2 q = pixel - rect.xy - shift*g;
	if (any(lessThan(q,vec2(0.0))) || any(greaterThanEqual(q,rect.zw))) {
		return vec2(-1.0);
	}
	return rect.xy + clamp(q,vec2(.5),rect.zw-.5);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * (hero ? vertex_tint : COLOR);
	if (wind_pose.x > 0.0 || previous_weight > 0.0) {
		vec4 rect = previous_weight > 0.0 ? blend_rect : wind_frame;
		vec2 motion = head_motion * smoothstep(5.0, 87.0, foot_line - (wind_pixel.y - rect.y));
		vec2 source = wind_source(wind_pixel + motion * previous_weight, rect, wind_pose);
		c = source.x < 0.0 ? vec4(0.0) : texture(TEXTURE, source * TEXTURE_PIXEL_SIZE);
		if (previous_weight > 0.0) {
			vec2 prior = wind_pixel - motion * (1.0 - previous_weight) - rect.xy + previous_shift + previous_rect.xy;
			vec2 old_uv = wind_source(prior, previous_rect, previous_wind);
			vec4 old = old_uv.x < 0.0 ? vec4(0.0) : texture(previous_sheet, old_uv / vec2(textureSize(previous_sheet, 0)));
			// Interpolate in premultiplied space to keep transparent edges clean.
			float fade = smoothstep(.16, .84, previous_weight);
			float a = mix(c.a, old.a, fade);
			c.rgb = mix(c.rgb * c.a, old.rgb * old.a, fade) / max(a, 0.0001);
			c.a = a;
		}
		c *= vertex_tint;
	}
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
