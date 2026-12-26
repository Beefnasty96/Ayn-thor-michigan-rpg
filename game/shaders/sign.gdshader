// Road signs and traffic lights (StreetSigns). COLOR = paint (alpha below 1: reflecting); the
// picture adds the white.
// UV2 = (lamp, start): lamp 0 none, 1-3 red / yellow / green of the main road, 4-6 of the side
// road, 7 flashing yellow, 8 flashing red, 9 off; start = seconds into the 60 s cycle.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/texel.gdshaderinc"

uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;

varying float lit;

float lamp_on(int lamp, float start) {
	if (lamp >= 9) return 0.0;
	if (lamp >= 7) return step(fract(TIME * 0.9 + (lamp == 8 ? 0.5 : 0.0)), 0.5);
	// Each road gets green, 4 s of yellow, then all wait 1.5 s on red.
	float t = mod(TIME + start, 60.0);
	bool side = lamp > 3;
	float from = side ? 31.5 : 0.0;
	float till = side ? 54.5 : 26.0;
	int now = t >= from && t < till ? 3 : t >= till && t < till + 4.0 ? 2 : 1;
	return now == (side ? lamp - 3 : lamp) ? 1.0 : 0.0;
}

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	int lamp = int(UV2.x + 0.5);
	lit = lamp == 0 ? -1.0 : lamp_on(lamp, UV2.y);
}

#define SHINE 0.3
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	float ink = textureGrad(letters, UV, at_most_48(dFdx(UV), dFdx(VERTEX)), at_most_48(dFdy(UV), dFdy(VERTEX))).r;
	vec3 paint = COLOR.rgb;
	if (lit > -0.5) {
		ALBEDO = paint * 0.12;
		EMISSION = paint * lit * 2.2;
	} else {
		ALBEDO = mix(paint, vec3(0.86), ink);
		EMISSION = ALBEDO * (COLOR.a < 0.75 ? 0.22 : 0.0);
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;   // undo the engine's flip: the mesh's normals are right
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
