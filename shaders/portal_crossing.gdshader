shader_type canvas_item;
render_mode unshaded;
uniform vec2 center;
varying vec2 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy - center;
}
void fragment() {
	float lip = 88.0 * sqrt(max(0.0, 1.0 - pow(min(abs(point.x)/148.0,1.0),2.0)));
	float d = lip - point.y + 2.0*sin(point.x*0.24);
	COLOR.rgb = mix(vec3(0.76,1.0,1.0),COLOR.rgb,smoothstep(0.0,64.0,d));
	COLOR.a *= smoothstep(-3.0,4.0,d);
}
