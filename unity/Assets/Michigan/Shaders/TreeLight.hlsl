// How the crowns of trees are lit: near ones, made of branch tips, and far ones, pictures on a strip, the same way
// (tree_light.gdshaderinc). Worked out per corner instead of per pixel, without looking anything up in the shadow map or the sky.
#ifndef MICHIGAN_TREE_LIGHT
#define MICHIGAN_TREE_LIGHT

float _TreeNear;                 // metres: trees closer than this are models, farther ones pictures (NearTrees.cs)

static const float FADE = 6.0;   // over these last metres one turns into the other

// What comes from the sky ...
float3 TreeSky(float3 n, float shade) { return lerp(float3(0.17, 0.17, 0.12), float3(0.36, 0.42, 0.50), n.y * 0.5 + 0.5) * shade; }

// ... and what comes from the sun.
float3 TreeSun(float3 n, float shade, float3 view, float3 toSun)
{
    float sun = max(0.0, (dot(n, toSun) + 0.40) / 1.40);
    // Leaves let some light through: against the sun they glow.
    float through = max(0.0, dot(view, toSun));
    through *= through * through;
    return float3(1.22, 1.16, 1.02) * (sun * shade * shade) + float3(0.30, 0.36, 0.09) * (through * shade * shade * (1.0 - 0.5 * sun));
}

float3 TreeLight(float3 n, float shade, float3 view, float3 toSun) { return TreeSky(n, shade) + TreeSun(n, shade, view, toSun); }

// No two trees of a kind have quite the same green. own: 0 to 1.
float3 TreeTint(float own)
{
    float b = frac(own * 7.31);
    return lerp(float3(0.88, 0.94, 0.96), float3(1.14, 1.02, 0.92), own) * (0.86 + 0.26 * b);
}

// No branches in the house one is in, where a crown reaches through its walls (Insides.Walled): the house is the cube from -1 to 1 of this.
float4 _HouseX, _HouseY, _HouseZ;
float3 InHouse(float3 world) { float4 p = float4(world, 1); return float3(dot(_HouseX, p), dot(_HouseY, p), dot(_HouseZ, p)); }
void OutOfHouse(float3 at) { clip(max(abs(at.x), max(abs(at.y), abs(at.z))) - 1.0); }
// And whole triangles that touch it, or the edges of thin branches are left as fine lines.
float4 Gone(float4 clip, float3 at) { return max(abs(at.x), max(abs(at.y), abs(at.z))) < 1.0 ? asfloat(0x7fc00000).xxxx : clip; }

// A number per pixel of the screen, spread evenly.
float TreeGrain(float2 p) { return frac(52.9829189 * frac(dot(floor(p), float2(0.06711056, 0.00583715)))); }

#endif
