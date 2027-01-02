shader_type canvas_item;
// Slice the moving stone along the curved front lip of its original socket.
uniform vec2 center;
varying vec2 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - center;
}
void fragment() {
	float lip = 114.0 * sqrt(max(0.0, 1.0 - pow(min(abs(point.x)/180.0, 1.0),2.0)));
	COLOR.a *= 1.0 - smoothstep(lip,lip+1.5,point.y);
	COLOR.rgb *= 1.0 - smoothstep(-55.0,115.0,point.y)*0.64;
}
