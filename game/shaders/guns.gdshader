// The guns one can customize (tools/weapons/guns): every face has its own color, as it is on the screen. UV.x says what it is made
// of (0.1 metal, 0.3 plastic, 0.5 wood, 0.7 what glows, 0.9 a pane, which is left out), UV.y how rough it is.
shader_type spatial;

// What the plastic is painted, and how it comes.
uniform vec3 paint = vec3(0.200, 0.198, 0.196);
const vec3 PLAIN = vec3(0.200, 0.198, 0.196);

#include "near.gdshaderinc"

void vertex() {
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

#define SHINE 0.45
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	if (UV.x > 0.8) {
		discard;
	}
	bool plastic = UV.x > 0.2 && UV.x < 0.4;
	bool glows = UV.x > 0.6;
	vec3 c = COLOR.rgb;
	if (plastic) {
		c *= paint / PLAIN;
	}
	c = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALBEDO = c;
	METALLIC = UV.x < 0.2 ? 0.35 : 0.0;
	ROUGHNESS = UV.y;
	SPECULAR = 0.45;
	EMISSION = glows ? c * 0.8 : vec3(0.0);
	AO = daylight;
}
