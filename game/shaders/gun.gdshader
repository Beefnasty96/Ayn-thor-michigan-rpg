// Guns: color, and a picture with the relief in red and green and the roughness in blue.
shader_type spatial;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap;

#include "near.gdshaderinc"

void vertex() {
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

#define SHINE 0.45
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 r = texture(relief, UV).rgb;
	vec3 c = texture(paint, UV).rgb;
	// Where tools/weapons/m1911.py paints the wood.
	bool wood = UV.x > 0.492 && UV.x < 0.73 && fract(UV.y / 0.498) > 0.31;
	ALBEDO = c;
	METALLIC = wood ? 0.0 : 0.45;
	ROUGHNESS = r.b;
	SPECULAR = 0.45;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
	AO = daylight;
}
