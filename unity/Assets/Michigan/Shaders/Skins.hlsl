// Furniture textures (skins.gdshaderinc of the Godot game, written by tools/make_furniture_textures.py): meters covered (x, y) and roughness of each layer.
#ifndef MICHIGAN_SKINS
#define MICHIGAN_SKINS

// The table itself is in SkinSizes.cs, which hands it over when the game starts: the graphics chip of the AYN Thor reads nonsense from a constant table this long
// written into the shader, and every surface then showed a single point of its texture.
float4 _SkinSizes[509];
#define SKIN(layer) _SkinSizes[layer].xyz

// The texture of a vertex colour. Those of the second page are marked by a tint nothing else has.
int SkinOf(float4 color) { return (int)(color.a * 255.0 + 0.5) + (color.r > 0.99 && color.g < 0.01 && color.b > 0.99 ? 256 : 0); }

// How much of its own light a layer has (1: screens; less: slush, warm food and fish tanks). Lamps (189) shine in their tint.
float GlowOf(int k)
{
    if (k == 185 || k == 187 || k == 208 || k == 234 || k == 271 || k == 298 || k == 303 || k == 333 || k == 335) return 1.0;
    if (k >= 357 && k <= 365 || k >= 389 && k <= 394 || k >= 431 && k <= 433 || k >= 458 && k <= 459 || k >= 495 && k <= 499) return 1.0;
    if (k == 211) return 0.8;
    return k == 229 || k == 231 || k == 278 || k == 282 || k == 310 || k == 345 || k == 331 ? 0.6 : 0.0;
}

#endif
