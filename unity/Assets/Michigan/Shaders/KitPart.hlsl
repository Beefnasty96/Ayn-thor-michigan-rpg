// The small things that stand outside come from a buffer for each tile (KitWork.Instance).
#ifndef MICHIGAN_KIT_PART
#define MICHIGAN_KIT_PART

struct KitPart { float4 x, y, z, more, tint; };          // the w of x, y and z: its place in the tile, z to the SOUTH as in Godot
StructuredBuffer<KitPart> _Parts;
int _First;                                              // the first one of this draw
float3 _Tile;                                            // where the tile stands in the scene

float3 KitRoot(KitPart k) { return _Tile + float3(k.x.w, k.y.w, 1000.0 - k.z.w); }
float3 KitTurn(KitPart k, float3 v) { return (k.x.xyz * v.x + k.y.xyz * v.y + k.z.xyz * v.z) * float3(1, 1, -1); }

// Panels of fences, gutters, posts and so on are meshes of 1 x 1, stretched here to more = (length, height, metres from the start of the
// fence, 1 at its end). off: metres off the stretched place. uv = (surface layer, 0: its own; part, + 32: more.w is how deep it is, + 16:
// only at the end). Returns the place to turn; at.xy: metres along and up. (fence.gdshader)
float3 KitStretch(KitPart k, float3 v, float2 off, inout int part, out float3 at)
{
    float2 size = k.more.xy;
    if (part >= 32) { part -= 32; v.z *= k.more.w; }
    else if (part >= 16)
    {
        part -= 16;
        if (k.more.w <= 0.5) { v = 0; off = 0; }
    }
    v.xy += off / size;
    at = float3(v.xy * size, v.z);
    at.x += k.more.z;
    return v;
}

#endif
