// Tall crops from far away (field_tops.gdshader, FieldTops.cs). color.rgb = half the tint, a = height over the ground / 4 m, uv = metres
// across and along the rows, uv2 = the ground texture and how far its rows are apart.
Shader "Michigan/FieldTops"
{
    Properties
    {
        [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {}
        [NoScaleOffset] _Noise ("Noise", 2D) = "gray" {}
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Off
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            TEXTURE2D_ARRAY(_Ground); SAMPLER(sampler_Ground);
            TEXTURE2D(_Noise); SAMPLER(sampler_Noise);
            static const float SHARP = 0.5;                                      // as in Terrain.shader

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; float3 normal : TEXCOORD2; float3 tint : TEXCOORD3; float2 place : TEXCOORD4; nointerpolation float2 look : TEXCOORD5; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                float3 at = TransformObjectToWorld(v.at);
                // The plants round the player stand here instead (Cover.CropView).
                at.y -= (1.0 - smoothstep(20.0, 43.0, distance(at, GetCameraPositionWS()))) * (v.color.a * 4.0 + 0.4);
                o.world = at; o.clip = TransformWorldToHClip(at);
                o.normal = v.normal; o.tint = v.color.rgb; o.uv = v.uv; o.look = v.uv2; o.place = float2(v.at.x, 1000.0 - v.at.z);
                return o;
            }

            float3 GroundAt(int k, float2 p, float2 dx, float2 dy)
            {
                float2 turn = float2(0.25, -0.25);                               // all of these repeat after 4 m
                return SAMPLE_TEXTURE2D_ARRAY_GRAD(_Ground, sampler_Ground, p * turn, k, dx * turn * SHARP, dy * turn * SHARP).rgb;
            }

            float4 Frag(Pixel i, bool front : SV_IsFrontFace) : SV_Target
            {
                int layer = (int)(i.look.x + 0.5);
                float2 dx = ddx(i.uv), dy = ddy(i.uv);
                // Twice, the second time between the rows: from above one sees no soil.
                float3 c = max(GroundAt(layer, i.uv, dx, dy), GroundAt(layer, i.uv + float2(i.look.y * 0.5, 1.48), dx, dy));
                float n1 = SAMPLE_TEXTURE2D(_Noise, sampler_Noise, i.place / 50.0).r, n3 = SAMPLE_TEXTURE2D(_Noise, sampler_Noise, i.place / 250.0).r;
                c *= i.tint * 2.0 * (0.80 + 0.22 * n1 + 0.18 * n3);
                // (The faces of this mesh look the way their normals do or the other way: as in Godot, those seen from behind are turned.)
                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye); toEye /= away;
                float3 n = normalize(i.normal);
                n = normalize(lerp(front ? n : -n, float3(0, 1, 0), 0.6));
                Light sun = GetMainLight();
                return float4(Finish(FromSRGB(c) * (Sun(n, toEye, sun.direction, sun.color, 1, 1) + Ambient(n)), away), 1);
            }
            ENDHLSL
        }
    }
}
