shader_type canvas_item;
uniform vec2 extent;
uniform vec2 center;
uniform float eaten : hint_range(0,1);
uniform bool bowl;
varying vec2 plate;

void vertex(){
	plate = (VERTEX-center)/extent + vec2(0.5);
}

void fragment(){
	// Reveal the stationary crockery from the far edge toward the diner.
	float edge = plate.x + 0.055*sin(plate.y*19.0) + 0.12*(plate.y-0.5);
	if (bowl) {
		// The surface of broth recedes toward the center of the bowl.
		edge = 1.0-length((plate-vec2(0.5,0.48))*vec2(1.9,2.4));
		edge = max(0.02,edge);
	}
	float progress = mix(-0.14,1.14,eaten);
	COLOR.a *= smoothstep(progress-0.035,progress+0.035,edge);
}
