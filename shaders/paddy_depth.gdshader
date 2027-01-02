shader_type canvas_item;
// Work in sprite-local world units so trimming and atlas UVs cannot expose a boot.
varying vec2 p;
varying vec4 tint;
uniform bool submerged = true;
uniform float step_phase = 0.0;
uniform float depth = 32.0;
uniform float side = -1.0;
uniform vec3 head_cut = vec3(0.0);
uniform bool reaching = false;
void vertex(){
	tint = COLOR;
	p = VERTEX * vec2(length(MODEL_MATRIX[0].xy),length(MODEL_MATRIX[1].xy));
}
void fragment(){
	// Opposite knee motion below the coat hem, anchored at the hips.
	if (abs(step_phase)>0.001 && p.y > -46.0) {
		float bend = smoothstep(-46.0,-12.0,p.y);
		float leg = smoothstep(-5.0,5.0,p.x)*2.0-1.0;
		vec2 shift = vec2(leg*step_phase*6.0, -max(leg*step_phase,0.0)*3.0);
		COLOR = tint * texture(TEXTURE,UV+vec2(side,-1.0)*shift*bend*TEXTURE_PIXEL_SIZE/0.411);
	}
	// Remove only the original head in the planting atlas during banter.
	if (head_cut.z > 0.0) {
		vec2 local = UV/TEXTURE_PIXEL_SIZE-head_cut.xy;
		float seam = clamp(5.0-0.58*local.x,-16.0,22.0);
		if (head_cut.z >= 3.0 && head_cut.z <= 5.0) {
			seam = clamp(-8.0-0.87*local.x,head_cut.z == 4.0 ? -69.0 : -45.0,27.0);
		}
		if (head_cut.z >= 6.0) {
			seam = clamp(-0.6*local.x,-25.0,16.0);
			if (local.x > 55.0) seam = -25.0+(local.x-55.0)*0.82;
		}
		if (local.y < seam) COLOR.a = 0.0;
	}
	if (submerged) {
		float level = -depth + 1.35*sin(TIME*4.1+p.x*0.135)+0.7*sin(p.x*0.32-TIME*3.0);
		// The outstretched hand is in front of the legs, just touching the surface.
		if(reaching) level += depth*smoothstep(24.0,48.0,p.x * side)*0.84;
		float above = level-p.y;
		COLOR.rgb = mix(COLOR.rgb,vec3(0.35,0.75,0.71),0.43*(1.0-smoothstep(0.0,9.0,above)));
		COLOR.a *= smoothstep(0.0,1.5,above);
	}
}
