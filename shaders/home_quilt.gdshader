shader_type canvas_item;

// The sprite uses the original bed's UVs. Keep the sides and foot tucked in.
uniform float lift = 0.0;
uniform float release = 0.0;
uniform float breath = 0.0;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - vec2(729.0, 570.0);
	float x = abs(p.x);
	float tuck = 1.0 - smoothstep(39.0, 110.0, x);
	float body = 1.0 - smoothstep(18.0, 72.0, x);
	float rise = lift * (1.0 - release);
	float lip = 4.0 + 0.032*x - (17.0 + breath)*tuck + 21.0*rise*tuck;
	lip += tuck*(1.7*sin(0.115*p.x) + 1.1*cos(0.21*p.x));
	float d = p.y - lip;
	float top = smoothstep(-1.5,0.0,d);
	float weight = (1.0 - smoothstep(101.0,137.0,p.y))*(1.0 - smoothstep(94.0,109.0,x));
	vec4 cloth = texture(TEXTURE, vec2(UV.x, (601.0 + max(d,0.0)*0.57)*TEXTURE_PIXEL_SIZE.y));
	// Soft shoulder roll, two creases below the arms, and the folded hem.
	float shoulder = body*(1.0-smoothstep(20.0,115.0,d));
	float crease = abs(x-40.0-0.25*d);
	float shade = 1.0 + 0.14*shoulder - 0.17*(1.0-smoothstep(0.0,9.0,crease))*(1.0-smoothstep(18.0,61.0,d));
	shade -= 0.13*(1.0-smoothstep(11.0,26.0,d));
	shade += 0.045*sin(0.14*x+0.04*d)*body;
	vec3 fill = cloth.rgb * shade;
	vec3 hem = texture(TEXTURE,vec2(713.0,517.0)*TEXTURE_PIXEL_SIZE).rgb;
	float fold = 10.0 + 2.5*cos(p.x*0.08);
	hem *= 0.78 + 0.2*(1.0-smoothstep(fold-5.0,fold,d));
	fill = mix(hem,fill,smoothstep(fold-1.0,fold,d));
	float ink = max(1.0-smoothstep(1.4,2.5,d),0.52*(1.0-smoothstep(0.6,1.7,abs(d-fold))));
	fill = mix(fill,vec3(0.045,0.027,0.025),ink);
	COLOR = vec4(fill,top*weight*(1.0-release))*tint;
}
