// Wooden walkways, see BoardwalkKit.
//   COLOR.rgb = the wood, COLOR.a = 1 a deck of boards, 0.5 a tread of two boards, 0 plain
//   UV = meters across the walk, meters along it
shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://shaders/sunlight.gdshaderinc"

const float BOARD = 0.145;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (COLOR.a > 0.25) {
		float px = max(fwidth(UV.y), 0.0001);
		float near = 1.0 - smoothstep(0.03, 0.10, px);
		float at = UV.y / BOARD;
		float board = floor(at);
		// Every board has a tone of its own, some are newer.
		float own = hash1(mod(board, 977.0));
		c *= mix(1.0, 0.88 + 0.22 * own, near);
		c = mix(c, vec3(0.60, 0.48, 0.34), near * step(0.95, own) * 0.6);
		// Dark gaps between them, never thinner than a pixel.
		float away = min(fract(at), 1.0 - fract(at)) * BOARD;
		float wide = max(0.006, px * 0.6);
		float gap = 1.0 - smoothstep(wide * 0.6, wide * 1.3, away);
		c *= 1.0 - 0.62 * gap * min(1.0, 0.008 / wide);
		// Worn pale in the middle, where people walk.
		c *= 1.03 - 0.05 * smoothstep(0.3, 1.4, abs(UV.x));
	}
	ALBEDO = pow(c, vec3(2.2));  // palette is written in sRGB
	ROUGHNESS = 0.9;
}
