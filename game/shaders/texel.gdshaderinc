// No texture of the world is sharper than 48 pixels per foot (tools/texel.py). Furniture and prints are
// stretched to many sizes, so theirs are held back here: `d` is how far the texture moves from one pixel of the
// screen to the next, `world` how far that is in meters. A step shorter than 1/48 foot counts as one of
// 1/48 foot, and so textureGrad() takes a coarser mipmap up close.
const float TEXEL = 0.00635;

vec2 at_most_48(vec2 d, vec3 world) {
	return d * max(1.0, TEXEL / max(length(world), 1e-6));
}
