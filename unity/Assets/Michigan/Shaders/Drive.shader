// Driveways, aprons at the curbs, walks of bricks, flower beds (yard_ground.gdshader). Laid by FrontYards and StreetEdges.
//   color.rgb = surface, uv = meters from the middle, meters along
//   uv2.y = 100 * surface + half width. Surfaces:
//     4 poured driveway, color.a: how old (0 to 0.45), + 0.5: only two strips for the wheels, grass between them
//     5 bricks or paving stones, color.a: how long one is
//     6 flower bed, color.a: 0 bark, 0.25 earth, 0.5 pebbles, 0.75 gravel
//     7 blacktop driveway, color.a: how old
//     8 gravel or dirt driveway, color.a: how old
//   uv2.x = drawing order; its fraction * 256 is the number of the driveway (surfaces 4, 7, 8). The two lowest bits are its style,
//     see FrontYards, the next two what the gravel is, the others only make each one different.
Shader "Michigan/Drive"
{
    Properties { [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry+6" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "Laid.hlsl"

            static const float3 WEED = float3(0.37, 0.47, 0.20), TAR = float3(0.12, 0.12, 0.13), GRAY = float3(0.30, 0.59, 0.11);

            // Whole numbers, so that FrontYards.Roll() gets the very same: real weeds stand in the painted cracks.
            uint Mixed(uint h)
            {
                h ^= h >> 15; h *= 0x2c1b3c6du;
                h ^= h >> 12; h *= 0x297a2d39u;
                return h ^ (h >> 15);
            }

            float Roll(int a, int b) { return float(Mixed(asuint(a) * 0x9e3779b1u + asuint(b) * 0x85ebca77u) & 0xffffu) / 65536.0; }

            // A line of straight pieces, `piece` meters long, -0.5 to 0.5; .y: how steep it is there.
            float2 Wander(float along, float piece, int id)
            {
                float q = along / piece; int k = (int)floor(q);
                float a = Roll(k, id), b = Roll(k + 1, id);
                return float2(lerp(a, b, q - (float)k) - 0.5, (b - a) / piece);
            }

            // The cracks of a driveway (the same as FrontYards.Cracks()): meters to the nearest one, meters along it, which one.
            float3 Cracks(float2 uv, float halfWide, int id, float many)
            {
                float3 best = float3(9, 0, 0);
                int k = (int)floor(uv.y / 2.4);
                if (Roll(k, id) < many)
                {
                    float2 w = Wander(uv.x, 0.45, id + 16 + 8 * k) * 0.38;
                    float slant = (Roll(k, id + 1) - 0.5) * 0.45, y = ((float)k + 0.35 + 0.3 * Roll(k, id + 2)) * 2.4 + slant * uv.x + w.x;
                    best = float3(abs(uv.y - y) / length(float2(1, slant + w.y)), uv.x + 20.0, (float)(k & 63));
                }
                int part = (int)floor(uv.y / 4.2);
                for (int side = 0; side < 2; side++)
                    if (Roll(part, id + 3 + side) < many * 0.75)
                    {
                        float2 w = Wander(uv.y, 0.55, id + 5 + side) * 0.5;
                        float x = ((float)side * 2.0 - 1.0) * halfWide * (0.12 + 0.55 * Roll(side, id + 7)) + w.x, d = abs(uv.x - x) / length(float2(1, w.y));
                        if (d < best.x) best = float3(d, uv.y, (float)(80 + side));
                    }
                return best;
            }

            // How much of a pixel a line covers that is `wide` meters wide and d meters away.
            float Line(float d, float wide, float px) { return clamp((wide * 0.5 + px * 0.5 - d) / px, 0.0, 1.0) * min(1.0, wide / px); }

            // Broken into small pieces, like the skin of an alligator: .x meters to the next crack, .y a number of the piece.
            float2 Shards(float2 p, float size)
            {
                float2 q = p / size, near = 9.0; int2 i = (int2)floor(q); float own = 0;
                for (int y = -1; y < 2; y++)
                    for (int x = -1; x < 2; x++)
                    {
                        int2 c = i + int2(x, y);
                        uint h = Mixed(asuint(c.x) * 0x9e3779b1u + asuint(c.y) * 0x85ebca77u);
                        float d = length(q - (float2(c) + float2(h & 0xffu, (h >> 8) & 0xffu) / 255.0));
                        if (d < near.x) { near = float2(d, near.x); own = float((h >> 16) & 0xffu) / 255.0; }
                        else if (d < near.y) near.y = d;
                    }
                return float2((near.y - near.x) * 0.5 * size, own);
            }

            // How far an edge that nobody mended has come in at `along` meters: bays, and small bites out of them.
            float Frayed(float2 ground, float along, int id) { return 0.60 * (Wander(along, 1.3, id).x + 0.5) + 0.28 * (Wander(along, 0.31, id + 1).x + 0.5) + 0.12 * Facet(ground, 0.12); }

            // Patches of angular shape, one in every `apart` meters at most, `big` meters: 1 inside, above 0 in the rim around it.
            float Patches(float2 ground, float2 uv, float halfWide, int id, float apart, float big, float many)
            {
                int k = (int)floor(uv.y / apart);
                float2 m = float2((Roll(k, id) - 0.5) * 2.0 * halfWide, ((float)k + 0.3 + 0.4 * Roll(k, id + 1)) * apart);
                float r = big * (0.45 + 0.55 * Roll(k, id + 2)) - length((uv - m) * float2(1.0, 0.7)) - 0.35 * big * Facet(ground, 0.24);
                return step(Roll(k, id + 3), many) * (0.5 * step(0.0, r) + 0.5 * step(0.10, r));
            }

            // Dark spots where cars have stood: angular, about one per car.
            float Oil(float2 ground, float2 uv, int id)
            {
                int k = (int)floor(uv.y / 5.2); float r = Roll(k, id + 9);
                float2 m = float2((r - 0.5) * 0.7, ((float)k + 0.35 + 0.3 * Roll(k, id + 10)) * 5.2);
                return step(0.45, r) * step(length((uv - m) * float2(1.0, 0.7)) + 0.35 * Facet(ground, 0.22), 0.26 + 0.28 * Roll(k, id + 11));
            }

            // Where the wheels roll.
            float Wheels(float x) { return 1.0 - smoothstep(0.16, 0.46, abs(abs(x) - 0.76)); }

            // Ground of a kind, compared to how light it is on the whole. scale: how much smaller than it is.
            float3 Grit(int k, float light, float2 p, float2 dx, float2 dy, float scale) { return GroundAt(k, p * scale, dx * scale, dy * scale) / light; }
            float3 Pale(float3 c, float color) { return lerp(dot(c, GRAY).xxx, c, color); }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 c = i.color.rgb; float old = i.color.a; float2 uv = i.uv.xy, ground = i.ground;
                float surface = floor(i.uv.w / 100.0 + 0.0001), halfWide = i.uv.w - surface * 100.0, edge = halfWide - abs(uv.x);
                int number = (int)floor(frac(i.uv.z) * 256.0), style = number & 3, id = number * 1024;
                float2 gx = ddx(ground), gy = ddy(ground);
                float px = max(fwidth(uv.x) + fwidth(uv.y), 0.0005), detail = 1.0 - smoothstep(0.03, 0.10, px);
                if (surface > 7.5)
                {
                    // Gravel or dirt. Styles: 0 fresh, 1 driven in, 2 grass between the tracks, 3 holes and weeds.
                    float f = Facet(ground, 0.30); int side = uv.x < 0.0 ? 40 : 42;
                    if (edge < Frayed(ground, uv.y, id + side) * (style == 0 ? 0.12 : style == 1 ? 0.30 : 0.55) - 0.02) discard;
                    if (style == 2 && abs(uv.x) < 0.06 + 0.42 * Frayed(ground, uv.y, id + side + 4)) discard;
                    int what = (number >> 2) & 3;
                    float3 grit = what == 1 ? Grit(SHINGLE, L_SHINGLE, ground, gx, gy, 2.2) : what == 2 ? Grit(DIRT, L_DIRT, ground, gx, gy, 1) : Grit(GRAVEL, L_GRAVEL, ground, gx, gy, what == 3 ? 1.9 : 1.0);
                    grit = Pale(grit, 0.3);
                    float rolled = style == 0 ? 0.0 : step(0.5, Wheels(uv.x + 0.24 * Wander(uv.y, 1.7, id + 48).x) + 0.30 * (Facet(ground, 0.13) - 0.5));
                    // Pressed in by the wheels: finer and darker. What they threw aside lies in ridges.
                    c *= lerp(grit, 0.60 + 0.40 * grit, rolled * 0.55) * lerp(1.03, 0.87, rolled);
                    if (what != 2)
                        // Worn through to the earth here and there.
                        c = lerp(c, Pale(Grit(DIRT, L_DIRT, ground, gx, gy, 1), 0.4) * float3(0.48, 0.43, 0.36), 0.75 * Patches(ground, uv, halfWide, id + 50, 2.6, 0.75, style == 0 ? 0.0 : style == 1 ? 0.30 : 0.60));
                    if (style == 3)
                    {
                        // Holes where the rain stands.
                        int k = (int)floor(uv.y / 3.1);
                        float2 m = float2((Roll(k, id + 12) < 0.5 ? -0.76 : 0.76) + 0.3 * (Roll(k, id + 13) - 0.5), ((float)k + 0.3 + 0.4 * Roll(k, id + 14)) * 3.1);
                        float hole = length((uv - m) * float2(1.0, 0.62)) + 0.16 * f - 0.14 - 0.22 * Roll(k, id + 15);
                        c *= 1.0 - (0.12 * step(hole, 0.10) + 0.22 * step(hole, 0.0)) * step(0.35, Roll(k, id + 16));
                    }
                    // Single bigger stones, and green between them.
                    float s = Facet(ground, 0.10);
                    c *= 1.0 + detail * (what == 2 ? 0.5 : 1.0) * (0.22 * step(0.965, s) - 0.20 * step(s, 0.035));
                    float green = (style == 0 ? 0.03 : style == 1 ? 0.10 : 0.26) * (0.5 + old) * (1.0 - rolled) * step(0.55, Facet(ground + 9.0, 0.7));
                    c = lerp(c, WEED * (0.8 + 0.4 * f), step(1.0 - green, Facet(ground, 0.085)) * detail);
                }
                else if (surface > 6.5)
                {
                    // Blacktop. Styles: 0 fresh sealcoat, 1 sealcoat worn off, 2 gray, its cracks filled with tar, 3 gray and falling apart.
                    float f = Facet(ground, 0.40), g = Facet(ground + 40.0, 1.6);
                    if (style > 1 && edge < Frayed(ground, uv.y, id + (uv.x < 0.0 ? 40 : 42)) * (style == 3 ? 0.40 : 0.14) - 0.02) discard;
                    float3 grit = px < 0.5 ? Grit(ASPHALT, L_ASPHALT, ground, gx, gy, 1) : 1.0; float rut = Wheels(uv.x);
                    c *= lerp(1.0, grit, 1.25) * (0.93 + 0.12 * g + 0.05 * rut);
                    float3 k = Cracks(uv, halfWide, id, style == 0 ? 0.22 : style == 1 ? 0.55 : 0.92);
                    if (style < 2)
                    {
                        // The sealer goes on in broad strokes, and wears off in flakes, first under the wheels.
                        float stroke = step(0.5, frac(uv.y / 1.7 + 0.30 * Wander(uv.x, 0.5, id + 12).x));
                        float3 seal = float3(0.192, 0.190, 0.190) * (0.96 + 0.09 * stroke) * lerp(1.0, grit, 0.45);
                        float worn = style == 0 ? 0.0 : (0.22 + 0.34 * old) * (0.45 + rut) + 0.30 * Wander(uv.y, 1.1, id + 13 + (uv.x < 0.0 ? 1 : 0)).x;
                        float flake = 0.34 * f + 0.40 * Facet(ground, 0.17) + 0.26 * Facet(ground, 0.075), bare = 0.42 * step(flake, worn + 0.10) + 0.46 * step(flake, worn - 0.04);
                        c = lerp(seal, c, lerp(style == 0 ? 0.0 : clamp(1.7 * worn - 0.42, 0.0, 0.88), bare, 1.0 - smoothstep(0.02, 0.07, px)));       // (from afar the average)
                        c *= 1.0 - (style == 0 ? 0.30 : 0.52) * Line(k.x, style == 0 ? 0.008 : 0.014, px);
                    }
                    else
                    {
                        // Mended with a square of new blacktop, tar around it.
                        int part = (int)floor(uv.y / 7.5);
                        if (Roll(part, id + 13) < 0.45)
                        {
                            float2 size = float2(0.45 + 0.6 * Roll(part, id + 14), 0.5 + 1.1 * Roll(part, id + 15));
                            float2 m = float2((Roll(part, id + 16) - 0.5) * 2.0 * max(halfWide - size.x, 0.0), ((float)part + 0.5) * 7.5 + (Roll(part, id + 17) - 0.5) * 3.0), d = abs(uv - m) - size;
                            float outside = max(d.x, d.y);
                            if (outside < 0.0) { c = float3(0.265, 0.265, 0.27) * grit * (0.96 + 0.08 * f); k.x = 9.0; }
                            c = lerp(c, TAR, Line(abs(outside), 0.05, px));
                        }
                        if (style == 2) c = lerp(c, TAR * (0.9 + 0.3 * f), Line(k.x, 0.055 + 0.04 * Wander(k.y, 0.23, id + 18).x, px));
                        else
                        {
                            // Where the ground gave way it is broken into small pieces; in the worst places they are gone.
                            int spot = (int)floor(uv.y / 3.4); float r = Roll(spot, id + 19);
                            float2 m = float2((Roll(spot, id + 20) < 0.5 ? -1.0 : 1.0) * (0.35 + 0.6 * Roll(spot, id + 21)) * halfWide * 0.8, ((float)spot + 0.35 + 0.3 * Roll(spot, id + 22)) * 3.4);
                            float inside = 0.30 + 0.75 * r - length((uv - m) * float2(1.0, 0.72)) - 0.30 * Facet(ground, 0.3);
                            if (r > 0.25 && inside > 0.0)
                            {
                                float2 s = Shards(uv, 0.15); float gap = Line(s.x, 0.015, px);
                                c *= 0.86 + 0.24 * s.y;
                                if (inside > 0.42 && s.y > 0.35) c = float3(0.43, 0.415, 0.385) * Pale(Grit(GRAVEL, L_GRAVEL, ground, gx, gy, 1.6), 0.3);
                                c *= 1.0 - 0.55 * gap;
                                c = lerp(c, WEED * (0.7 + 0.5 * f), detail * step(s.x, 0.014) * step(0.80, Facet(ground, 0.13)));
                                k.x = 9.0;
                            }
                            c *= 1.0 - 0.10 * Line(k.x, 0.10, px);       // crumbled along the crack
                            c *= 1.0 - 0.68 * Line(k.x, 0.028, px);
                        }
                    }
                    // Green comes up wherever it is open.
                    float open = style == 3 ? 0.40 : style == 1 ? 0.13 : style == 2 ? 0.05 : 0.0;
                    c = lerp(c, WEED * (0.75 + 0.5 * Own(floor(uv * 9.0))), detail * Weeds(k.y, k.x, k.z, open));
                    c = lerp(c, WEED * (0.75 + 0.5 * f), detail * step(1.0 - 1.2 * open, Facet(ground, 0.085)) * step(edge, 0.28));
                    c *= 1.0 - 0.20 * Oil(ground, uv, id);
                }
                else if (surface > 5.5)
                {
                    // A bed: what the ground around it can't be.
                    int what = old < 0.12 ? CHIPS : old < 0.37 ? DIRT : old < 0.62 ? SHINGLE : GRAVEL;
                    float light = old < 0.12 ? L_CHIPS : old < 0.37 ? L_DIRT : old < 0.62 ? L_SHINGLE : L_GRAVEL;
                    c *= Pale(Grit(what, light, ground, gx, gy, 1.6), 0.35);
                }
                else if (surface > 4.5)
                {
                    // Bricks in rows across the way, each second row moved by half of one.
                    float2 size = float2(old, old * 0.5), q = uv / size;
                    q.x += 0.5 * Mod(floor(q.y), 2.0);
                    float2 row = floor(q), far = (0.5 - abs(q - row - 0.5)) * size;
                    float near = 1.0 - smoothstep(0.02, 0.08, px), sides = step(edge, 0.14) * step(-0.01, edge);       // a row along both edges
                    float r = lerp(Own(row), Own(float2(floor(uv.y / old), 3.0 * sign(uv.x))), sides);
                    c *= lerp(0.97, 0.80 + 0.36 * r, near) * (0.93 + 0.10 * Facet(ground, 0.45) + 0.05 * step(0.5, frac(uv.y / 1.15)));       // laid from several pallets
                    c *= 1.0 - 0.10 * sides;
                    float gap = lerp(min(far.x, far.y), min(abs(edge - 0.14), (0.5 - abs(frac(uv.y / old) - 0.5)) * old), sides);
                    c *= 1.0 - 0.38 * near * step(gap, 0.006);
                    c = lerp(c, WEED, near * step(0.95, Own(floor(uv * 5.0) + 7.0)) * step(gap, 0.016));
                }
                else
                {
                    // Poured concrete. Styles: 0 plain, 1 pebbles showing between smooth borders, 2 cracks filled with tar, 3 broken up.
                    float two = step(0.5, old), f = Facet(ground, 0.4); old = (old - 0.5 * two) * 2.2;
                    if (two > 0.5 && abs(uv.x) < 0.40 + 0.10 * f) discard;
                    float2 size = float2(two > 0.5 ? 100.0 : max(halfWide, 1.2), 1.8 + 0.6 * (float)((number >> 4) & 3)), at = float2(uv.x + 50.0 * two, uv.y);
                    float3 tone = Slabs(at, size, style == 3 ? max(old, 0.85) : style == 1 ? 0.0 : old, detail);
                    float2 q = at / size, far = (0.5 - abs(frac(q) - 0.5)) * size;
                    if (style == 1)
                    {
                        float rim = step(min(min(far.x, far.y), edge), 0.085);
                        c *= lerp(Pale(Grit(SHINGLE, L_SHINGLE, ground, gx, gy, 2.6), 0.5) * float3(0.93, 0.89, 0.82), 1.02, rim);
                    }
                    else if (style > 1)
                    {
                        float3 k = Cracks(uv, halfWide, id, style == 2 ? 0.80 : 0.75);
                        if (style == 2) c = lerp(c, TAR * 1.3, Line(k.x, 0.045 + 0.03 * Wander(k.y, 0.23, id + 18).x, px));
                        else
                        {
                            // One slab was mended with blacktop, others have sunk in.
                            float r = Roll((int)floor(q.x) + 8, id + 24 + (int)floor(q.y));
                            c *= r > 0.75 ? 0.88 : 1.0;
                            if (r < 0.09 && two < 0.5) c = float3(0.33, 0.325, 0.32) * Grit(ASPHALT, L_ASPHALT, ground, gx, gy, 1);
                            c *= 1.0 - 0.62 * Line(k.x, 0.022, px);
                            c = lerp(c, WEED * (0.75 + 0.5 * f), detail * Weeds(k.y, k.x, k.z, 0.34));
                        }
                    }
                    c *= tone;
                    // Rust, moss and dirt.
                    c *= lerp(1.0, float3(0.90, 0.91, 0.82), Patches(ground, uv, halfWide, id + 50, 3.1, 0.7, 0.9 * old));
                    c *= 1.0 - 0.14 * Oil(ground, uv, id) * (1.0 - two);
                    c *= 1.0 - 0.05 * old * Wheels(uv.x);
                }
                return Lit(c, i);
            }
            ENDHLSL
        }
    }
}
