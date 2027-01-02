shader_type canvas_item;
uniform float motion = 0.0;
uniform float phase = 0.0;
uniform float pulse = 0.0;
void fragment(){
	vec2 q = (UV-0.5)*2.0;
	float t = TIME+phase;
	float angle = atan(q.y,q.x+0.00001);
	float radius = length(q)+sin(5.0*angle+3.0*t)*0.016+sin(11.0*angle-t*4.0)*0.009;
	float strength = 0.24+motion*0.38+pulse*0.35;
	float light = 0.0;
	for(int i=0;i<3;i++){
		float life=fract(t*0.53+float(i)/3.0);
		float edge=abs(radius-(0.32+0.63*life));
		light+= (1.0-smoothstep(0.008,0.048,edge))*(1.0-life)*(0.65+0.35*sin(angle*3.0+t+float(i)));
	}
	float contact = (1.0-smoothstep(0.01,0.065,abs(radius-0.36)))*smoothstep(-0.08,0.17,q.y);
	float foam = clamp(light*strength+0.72*contact,0.0,1.0);
	float shade = (1.0-smoothstep(0.25,0.64,radius))*0.3*smoothstep(-0.15,0.08,q.y);
	COLOR=vec4(mix(vec3(0.08,0.42,0.43),vec3(0.94,1.0,0.97),smoothstep(0.0,0.28,foam)),max(shade,foam));
}
