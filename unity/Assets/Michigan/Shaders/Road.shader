// Roads, paths, railways, sidewalks and bridges (road.gdshader, laid.gdshaderinc).
//   color.rgb = surface, color.a = 0.5 centre line, 1.0 railway,
//   one way: 0.3 lane lines, 0.1 / 0.2 highway along / against the line: lane and edge lines
//   uv  = meters from the middle, meters along the road
//   uv2 = drawing order where roads cross, 100 * surface + half width
//         (surface 0 asphalt, 1 concrete slabs, 2 dirt or gravel with uneven edges,
//         color.a > 0.01 on concrete: slabs are square, the pavement downtown,
//         3 crosswalk paint: bars where color.a < 0.5, else two lines, 4 airfields: slabs of six meters)
Shader "Michigan/Road"
{
    Properties { [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {} }
    SubShader
    {
        // Before the ground, which is then only drawn where no road is.
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry+5" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float _Unused;
        CBUFFER_END
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"

            TEXTURE2D_ARRAY(_Ground); SAMPLER(sampler_Ground);
            static const float SHARP = 0.5;
            static const int DIRT = 21, GRAVEL = 22, ASPHALT = 31;               // GroundLayers.cs
            static const float L_DIRT = 0.364, L_GRAVEL = 0.441, L_ASPHALT = 0.350; // how light each is on the whole

            struct Vertex { float3 at : POSITION; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float4 color : COLOR;
                float4 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float2 ground : TEXCOORD2;                                        // meters in the tile, to the east and to the SOUTH
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.color = v.color;
                o.uv = float4(v.uv, v.uv2);
                o.ground = float2(v.at.x, 1000.0 - v.at.z);
                // Roads lie only centimeters above the ground. Far away the depth buffer can't tell them apart, so give them the depth
                // of a point slightly nearer (same place on the screen).
                float3 eye = GetCameraPositionWS(), way = o.world - eye;
                float d = length(way), pull = min(v.uv2.x * (2e-4 * d + 1e-6 * d * d), 6.0);
                if (o.clip.w > 0.5)
                {
                    float4 nearer = TransformWorldToHClip(eye + way * (1.0 - pull / d));
                    o.clip.z = nearer.z / nearer.w * o.clip.w;
                }
                return o;
            }

            float3 GroundAt(int k, float2 p, float2 dx, float2 dy)
            {
                float2 turn = float2(0.25, -0.25);                               // (Unity keeps pictures upside down, compared to Godot.)
                return SAMPLE_TEXTURE2D_ARRAY_GRAD(_Ground, sampler_Ground, p * turn, k, dx * turn * SHARP, dy * turn * SHARP).rgb;
            }

            float Mod(float a, float b) { return a - b * floor(a / b); }
            float2 Mod(float2 a, float b) { return a - b * floor(a / b); }
            float Own(float2 p) { return frac(sin(dot(Mod(p, 289.0), float2(12.9898, 78.233))) * 43758.5453); }

            // Flat ground is cut into triangles too, `side` meters wide: a number of its own for the one p is in.
            float Facet(float2 p, float side)
            {
                float2 q = float2(p.x + 0.5 * p.y, p.y) / side, i = floor(q), f = q - i;
                return frac(sin(dot(float3(Mod(i, 400.0), step(1.0, f.x + f.y)), float3(12.9898, 78.233, 37.719))) * 43758.5453);
            }

            // How green a joint is at `along` meters: weeds are small triangles that grow out of it. off: meters from its middle.
            float Weeds(float along, float off, float id, float many)
            {
                float r = Own(float2(floor(along / 0.11), id));
                many *= 0.2 + 1.5 * Own(float2(id, 7.0));                        // some joints are full of them, some have none
                float tall = (0.02 + 0.08 * frac(r * 57.0)) * step(1.0 - many, r) * step(0.35, Own(float2(floor(along / 0.9), id + 3.0)));
                float wide = 0.25 + 0.30 * frac(r * 311.0);
                return step(abs(off), tall * (1.0 - abs(frac(along / 0.11) - 0.5 - (0.5 - wide) * (2.0 * frac(r * 173.0) - 1.0)) / wide));
            }

            // Poured concrete in slabs of `size` meters. Every slab has a tone of its own; some have cracked, some were poured again.
            // old: 0 new to 1 worn out. Returns the color to multiply with.
            float3 Slabs(float2 uv, float2 size, float old, float detail)
            {
                float2 id = floor(uv / size), at = uv - id * size;
                float r = Own(id), tone = r > 0.93 ? 1.10 : 0.90 + 0.13 * r;
                float3 c = float3(tone, tone, tone * (0.955 + 0.045 * frac(r * 17.0)));
                // Worn corners: flat triangles, a little darker.
                float2 far = min(at, size - at);
                c *= 1.0 - 0.10 * step(far.x + far.y, 0.22 * frac(r * 91.0) * old);
                if (detail > 0.0)
                {
                    float split = step(size.x, 90.0);
                    float joint = max(step(far.x, 0.011) * split, step(far.y, 0.011));
                    // A crack from side to side, or from a joint to a side.
                    float broken = step(1.0 - 0.16 - 0.42 * old, frac(r * 23.0)) * step(r, 0.93);
                    float slant = frac(r * 71.0) - 0.5, turned = step(0.5, frac(r * 131.0)) * split;
                    float w = lerp(at.x, at.y, turned), v = lerp(at.y, at.x, turned), whole = lerp(size.y, min(size.x, 3.0), turned);
                    float way = whole * (0.5 + 0.5 * slant) + slant * w * 0.7 + 0.09 * (abs(frac(w * 1.3 + r * 9.0) * 2.0 - 1.0) - 0.5) + 0.03 * abs(frac(w * 4.7) * 2.0 - 1.0);
                    float crack = broken * step(abs(v - way), 0.009);
                    c *= 1.0 - detail * (0.34 * joint + 0.42 * crack * (1.0 - joint));
                    float green = max(Weeds(uv.x, far.y, id.y + step(at.y, size.y * 0.5) + 11.0, 0.10 + 0.5 * old), split * Weeds(uv.y, far.x, id.x + step(at.x, size.x * 0.5) + 37.0, 0.10 + 0.5 * old));
                    green = max(green, broken * Weeds(w, v - way, r * 40.0, 0.15 + 0.5 * old));
                    c = lerp(c, float3(0.50, 0.66, 0.28) * (0.75 + 0.5 * Own(floor(uv * 9.0))), green * detail);
                }
                return c;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 c = i.color.rgb; float paint = i.color.a; float2 uv = i.uv.xy;
                float surface = floor(i.uv.w / 100.0 + 0.0001), halfWide = i.uv.w - surface * 100.0, edge = halfWide - abs(uv.x);
                float2 gx = ddx(i.ground), gy = ddy(i.ground);
                float across = fwidth(uv.x), px = across + fwidth(uv.y), detail = 1.0 - smoothstep(0.03, 0.10, px);
                if (surface > 3.5)
                    c *= 0.96 * Slabs(uv + 5000.0, 6.1, 0.55, 1.0 - smoothstep(0.05, 0.22, px));
                else if (surface > 2.5)
                {
                    float on = paint < 0.5 ? step(frac(uv.y / 1.22), 0.5) : step(edge, 0.3);
                    clip(on - 0.5);
                }
                else if (surface > 1.5)
                {
                    // Dirt and gravel with uneven edges. (The color is in the vertices.)
                    float f = Facet(i.ground, 1.25);
                    clip(edge - (f - 0.35) * 0.6);
                    float3 grit = GroundAt(f > 0.5 ? GRAVEL : DIRT, i.ground, gx, gy) / (f > 0.5 ? L_GRAVEL : L_DIRT);
                    c *= 0.92 * lerp(dot(grit, float3(0.30, 0.59, 0.11)).xxx, grit, 0.3);
                }
                else if (surface > 0.5)
                {
                    bool square = paint > 0.01;                                  // pavement downtown
                    c *= (square ? 0.96 : 0.90) * Slabs(float2(square ? uv.x : uv.x + 40.0, uv.y), float2(square ? 1.5 : 100.0, 1.5), square ? 0.12 : 0.40, detail);
                }
                else
                {
                    c *= 1.16;
                    if (px < 0.5) c *= GroundAt(ASPHALT, i.ground, gx, gy) / L_ASPHALT;
                    if (paint > 0.05 && paint < 0.4)
                    {
                        // One-way: white dashes between lanes, on highways yellow left and white right edge lines.
                        float lanes = max(1.0, round((2.0 * halfWide - 3.5) / 3.7));
                        float side = paint > 0.15 && paint < 0.25 ? -uv.x : uv.x;  // to the right
                        float highway = step(paint, 0.25), lane = lanes > 1.5 ? 3.66 : 4.3;
                        float x = side + highway * 0.95 + lanes * lane * 0.5;    // from the left line; the shoulder is wider on the right
                        float wide = max(0.07, 0.6 * across), k = round(x / lane);
                        float on = 1.0 - smoothstep(wide * 0.8, wide * 1.2, abs(x - k * lane));
                        float inner = step(0.5, k) * step(k, lanes - 0.5), between = inner * step(0.75, frac(uv.y / 12.0));
                        float edges = highway * step(0.0, k + 0.5) * step(k, lanes + 0.5) * (1.0 - inner);
                        float3 mark = highway * step(k, 0.5) > 0.5 ? float3(0.85, 0.68, 0.18) : float3(0.82, 0.82, 0.80);
                        c = lerp(c, mark, on * max(between, edges) * min(1.0, 0.09 / wide));
                    }
                    else if (paint > 0.4 && paint < 0.75)
                        // Dashed yellow centre line.
                        c = lerp(c, float3(0.85, 0.68, 0.18), (1.0 - step(0.12, abs(uv.x))) * step(0.45, frac(uv.y / 12.0)));
                }
                if (surface < 0.5 && paint > 0.75)
                {
                    // Two steel rails on gravel with sleepers.
                    c = lerp(c, float3(0.22, 0.16, 0.11), step(0.6, frac(uv.y / 0.65)) * (1.0 - step(1.25, abs(uv.x))));
                    c = lerp(c, float3(0.55, 0.55, 0.58), 1.0 - step(0.06, abs(abs(uv.x) - 0.72)));
                }
                // Every triangle in one light.
                float3 toEye = GetCameraPositionWS() - i.world;
                float3 n = normalize(cross(ddx(i.world), ddy(i.world)) + float3(0, 1e-9, 0));
                if (dot(n, toEye) < 0) n = -n;
                float away = length(toEye);
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = Sun(n, toEye / away, sun.direction, sun.color, shadow, 0.9) + Ambient(n);
                return float4(Finish(FromSRGB(c) * light + 1.28 * Sheen(n), away), 1);
            }
            ENDHLSL
        }

        // Only for bridges: roads lie flat on the ground.
        Pass
        {
            Name "Shadow"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            float4 Vert(float3 at : POSITION) : SV_POSITION
            {
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(at), _LightDirection, _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
