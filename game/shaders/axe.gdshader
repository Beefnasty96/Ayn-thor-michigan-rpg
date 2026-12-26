// The fire axe and the shovel: color, and a picture with the relief in red and green and the roughness in blue.
shader_type spatial;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap;
uniform float blood = 0.0;

#include "near.gdshaderinc"

void vertex() {
	POSITION = place(PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)));
}

#define SHINE 0.45
#include "res://shaders/sunlight.gdshaderinc"

void fragment() {
	vec3 r = texture(relief, UV).rgb;
	vec3 c = texture(paint, UV).rgb;
	// Where tools/weapons/fire_axe.py paints the handle, and the red.
	float wood = step(0.505, UV.y);
	float bare = (1.0 - wood) * (1.0 - smoothstep(0.05, 0.2, c.r - c.g));
	// Blood spreads from the edge, in runs and drops.
	float runs = sin(UV.y * 61.0) * 0.05 + sin(UV.y * 143.0 + 1.7) * 0.03 + sin(UV.x * 97.0 + UV.y * 211.0) * 0.03;
	float wet = (1.0 - wood) * smoothstep(0.0, 0.02, UV.x + runs - mix(0.97, 0.66, blood)) * step(0.001, blood);
	ALBEDO = mix(c, vec3(0.16, 0.008, 0.008), wet * 0.92);
	METALLIC = 0.6 * bare * (1.0 - wet);
	ROUGHNESS = mix(r.b, 0.22, wet);
	SPECULAR = 0.45;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.8;
	AO = daylight;
}
