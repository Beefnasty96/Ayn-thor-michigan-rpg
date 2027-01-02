// Lakes, the Great Lakes, rivers and streams: flat triangles that rock a little, each in its own light (water.gdshader).
// Opaque for speed. What the vertices carry: see WaterMesh.cs. Not here yet: the holes boats make.
Shader "Michigan/Water"
{
    Properties { [Toggle(_FAR)] _Far ("Far away", Float) = 0 }
    SubShader
    {
        // Before the ground, which is then only drawn where it is above the water.
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry+6" }
        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma shader_feature_local _FAR
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Far;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"

            struct Vertex { float3 at : POSITION; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float4 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 place : TEXCOORD2;                         // meters in the tile, to the east and to the SOUTH; how steep
                nointerpolation float3 deep : TEXCOORD3;
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.uv = float4(v.uv, v.uv2);
                o.place = float3(v.at.x, 1000.0 - v.at.z, v.color.g);
                int kind = (int)(v.color.r * 4.0 + 0.5);
                float3 c = float3(0.10, 0.33, 0.40);              // Great Lakes: clear blue green
                if (kind == 1) c = float3(0.11, 0.27, 0.33);
                else if (kind == 2) c = float3(0.17, 0.24, 0.20);
                else if (kind == 3) c = float3(0.20, 0.24, 0.19); // rivers carry silt and tannin
                o.deep = FromSRGB(c);
            #ifdef _FAR
                // The distant ground is coarse and would cover the rivers: draw water as if a little nearer.
                float3 eye = GetCameraPositionWS(), way = o.world - eye;
                float d = length(way), pull = min(d * 0.012, 60.0) * (kind == 3 ? 1.0 : 0.15);
                if (o.clip.w > 0.5)
                {
                    float4 nearer = TransformWorldToHClip(eye + way * (1.0 - pull / d));
                    o.clip.z = nearer.z / nearer.w * o.clip.w;
                }
            #endif
                return o;
            }

            // Flat ground is cut into triangles too, `side` meters wide: a number of its own for the one p is in.
            float Facet(float2 p, float side)
            {
                float2 q = float2(p.x + 0.5 * p.y, p.y) / side, i = floor(q), f = q - i;
                i -= 400.0 * floor(i / 400.0);
                return frac(sin(dot(float3(i, step(1.0, f.x + f.y)), float3(12.9898, 78.233, 37.719))) * 43758.5453);
            }

            // The sky as water this rough mirrors it (ProceduralSkyMaterial of the Godot version, blurred), linear: at the horizon half
            // of it is the blue above.
            float3 Sky(float up)
            {
                float3 low = FromSRGB(float3(0.70, 0.78, 0.86)), high = FromSRGB(float3(0.32, 0.52, 0.80));
                return lerp(low, high, 0.5 + 0.5 * saturate(up * 2.0));
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float2 p = i.place.xy, flow = i.uv.xy;
                float wide = max(length(ddx(p)), length(ddy(p)));
                float close = 1.0 - smoothstep(0.4, 1.6, wide);   // far away the triangles are too small to be drawn one by one
                float speed = length(flow), foam = 0.0, own;
            #ifndef _FAR
                if (speed > 0.03)
                {
                    // The triangles ride on the current. Two copies take turns, each fading out before it has been stretched too far
                    // by currents that differ from place to place.
                    const float LIFE = 4.0;
                    float a = frac(_Time.y / LIFE), b = frac(_Time.y / LIFE + 0.5);
                    float fa = Facet(p - flow * (a - 0.5) * LIFE, 2.5), fb = Facet(p - flow * (b - 0.5) * LIFE + float2(3.1, 1.7), 2.5);
                    own = lerp(fa, fb, abs(a - 0.5) * 2.0);
                    // Flecks of foam show which way it runs; rapids and falls turn white.
                    float rough = saturate(i.place.z * 1.3 + (speed - 0.5) * 0.10);
                    foam = smoothstep(0.975 - rough * 0.80, 1.0 - rough * 0.70, own) * (0.20 + 0.80 * rough) * lerp(rough, 1.0, close);
                }
                else
            #endif
                    own = Facet(p, 4.0);
                float rock = _Time.y * (0.5 + 0.5 * own) + own * 40.0;
                float3 n = normalize(float3(0.018 * sin(rock) * close, 1.0, -0.018 * cos(rock * 0.83) * close));
                float3 toEye = GetCameraPositionWS() - i.world;
                float away = length(toEye); toEye /= away;
                float nv = max(dot(n, toEye), 0.0001);
                float fres = pow(1.0 - saturate(nv), 4.0);
                float3 c = lerp(i.deep * 1.25, float3(0.071, 0.172, 0.268), fres * 0.35) * (1.0 + (own - 0.5) * 0.30 * close);
                float gloss = 0.5, spec = 0.22;
                if (i.uv.w > 0.0)
                {
                    // A small stream: shallow at the sides, then wet mud.
                    float f = Facet(p, 0.625), edge = i.uv.w - abs(i.uv.z) + (f - 0.5) * 0.5;
                    clip(edge + 0.25);
                    float3 bed = float3(0.080, 0.056, 0.034) * (0.85 + 0.3 * f);
                    if (edge < 0.0) { c = bed; foam = 0.0; gloss = 0.8; spec = 0.2; }
                    else if (edge < 0.45) c = lerp(bed, c, 0.55);
                }
                c = lerp(c, float3(0.70, 0.74, 0.74), foam);
                gloss = lerp(gloss, 0.8, foam);

                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                // (Plain Lambert light: the Godot shader names no other.)
                float3 o = c * (saturate(dot(n, sun.direction)) * shadow * sun.color + Ambient(n));
                // The sun on it (GGX), and the sky mirrored in it, as Godot does both.
                float f0 = 0.16 * spec * spec, f90 = saturate(50.0 * f0), a = gloss * gloss;
                float3 h = normalize(toEye + sun.direction);
                float nl = saturate(dot(n, sun.direction)), nh = saturate(dot(n, h)), lh = saturate(dot(sun.direction, h));
                float k = 1.0 + (a * a - 1.0) * nh * nh, D = a * a / (k * k), V = 0.5 / max(lerp(2.0 * nl * nv, nl + nv, a), 0.0001), x = 1.0 - lh, x2 = x * x;
                o += nl * D * V * (f0 + (f90 - f0) * x2 * x2 * x) * shadow * sun.color;
                float4 r = gloss * float4(-1.0, -0.0275, -0.572, 0.022) + float4(1.0, 0.0425, 1.04, -0.04);
                float e = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
                float2 env = float2(-1.04, 1.04) * e + r.zw;
                o += (env.x * f0 + env.y * f90) * Sky(2.0 * dot(n, toEye) * n.y - toEye.y);
                return float4(Finish(o, away), 1);
            }
            ENDHLSL
        }
    }
}
