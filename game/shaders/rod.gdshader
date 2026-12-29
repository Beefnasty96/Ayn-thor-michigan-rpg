// A fishing rod in the hands: plain colors, and it bends towards the fish.
shader_type spatial;

uniform vec3 pull = vec3(0.0);       // how far its tip is drawn aside, meters
uniform float far = 1.6;             // from the hand to the tip

#include "near.gdshaderinc"

void vertex() {
	float t = clamp(VERTEX.y / far, 0.0, 1.0);
	VERTEX += pull * t * t;
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

#define SHINE 0.45
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	AO = daylight;
}
