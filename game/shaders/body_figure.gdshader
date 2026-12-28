// The figure on the health page and in the corner of the screen: the player's own body, each part in the color of its
// damage. The corners say which part they are on (red) and how the light falls (green). See BodyFigure.
shader_type canvas_item;

const int PARTS = 17;
uniform vec4 tint[PARTS] : source_color;
// Per part: 1 a clean bandage, 0.5 a dirty one; 1 a splint; how infected; 1 chosen.
uniform vec4 dress[PARTS];
uniform float beat = 0.0;       // 0 to 1, for the chosen one
uniform float size = 1.0;       // pixels per meter

varying flat int part;
varying float light;
varying vec2 at;

void vertex() {
	part = int(COLOR.r * 255.0 + 0.5);
	light = COLOR.g;
	at = VERTEX;
}

void fragment() {
	vec4 d = dress[part];
	vec3 c = tint[part].rgb;
	c = mix(c, vec3(0.42, 0.52, 0.10), d.z * 0.45);
	if (d.x > 0.0) {
		// Gauze, wound around.
		float turn = fract((at.y + at.x * 0.35) * 26.0);
		vec3 cloth = mix(vec3(0.60, 0.44, 0.33), vec3(0.93, 0.91, 0.86), step(0.75, d.x));
		c = mix(c, cloth * (0.80 + 0.20 * smoothstep(0.0, 0.25, turn)), 0.88 * step(0.10, turn));
	}
	if (d.y > 0.0) {
		float slat = fract(at.x * 17.0 + 0.2);
		c = mix(c, vec3(0.52, 0.34, 0.16), 0.85 * step(0.55, slat));
	}
	c *= mix(0.50, 1.12, light);
	c = mix(c, vec3(1.0), d.w * (0.10 + 0.22 * beat));
	COLOR = vec4(c, tint[part].a);
}
