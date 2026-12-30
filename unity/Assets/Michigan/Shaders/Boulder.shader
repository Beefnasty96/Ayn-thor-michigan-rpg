// The boulders in the wild (boulder.gdshader, Boulders.cs). color.rgb = the stone, color.a = how much moss grows on it,
// uv.x = darker towards the ground, uv.y and uv2 = where the face looks.
Shader "Michigan/Boulder"
{
    Properties
    {
        [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {}
        [NoScaleOffset] _Noise ("Noise", 2D) = "gray" {}
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float _Unused;
        CBUFFER_END
        struct Vertex { float3 at : POSITION; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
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
            TEXTURE2D(_Noise); SAMPLER(sampler_Noise);
            static const float SHARP = 0.5, L_ROCK = 0.467;
            static const int MOSS = 14, ROCK = 20;     // GroundLayers.cs

            struct Pixel { float4 clip : SV_POSITION; float4 color : COLOR; float3 world : TEXCOORD0; float3 at : TEXCOORD1; nointerpolation float3 way : TEXCOORD2; float light : TEXCOORD3; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world);
                o.color = v.color; o.light = v.uv.x; o.way = float3(v.uv.y, v.uv2);
                o.at = float3(v.at.x, v.at.y, 1000.0 - v.at.z);                      // meters in the tile, z to the SOUTH
                return o;
            }

            float3 GroundAt(int k, float2 p, float2 dx, float2 dy)
            {
                float2 turn = float2(0.25, -0.25);
                return SAMPLE_TEXTURE2D_ARRAY_GRAD(_Ground, sampler_Ground, p * turn, k, dx * turn * SHARP, dy * turn * SHARP).rgb;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                // Each face takes the texture from the side it looks to most: they are flat, so there is no seam within one.
                float3 n = normalize(i.way), a = abs(n);
                float2 p = a.y > max(a.x, a.z) * 0.9 ? i.at.xz : a.x > a.z ? i.at.zy : i.at.xy, dx = ddx(p), dy = ddy(p);
                float r = SAMPLE_TEXTURE2D_GRAD(_Noise, sampler_Noise, p / 5.0, dx / 5.0, dy / 5.0).r, moss = i.color.a * smoothstep(-0.25, 0.85, n.y) + (r - 0.5) * 0.9;
                float3 c;
                if (moss > 0.46) c = GroundAt(MOSS, p, dx, dy) * 0.92;
                else
                {
                    c = GroundAt(ROCK, p, dx, dy) / L_ROCK;
                    c = i.color.rgb * lerp(dot(c, 0.333).xxx, c, 0.3);
                }
                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye);
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                return float4(Finish(FromSRGB(saturate(c * i.light)) * (Sun(n, toEye / away, sun.direction, sun.color, shadow, 1) + Ambient(n)) + Sheen(n), away), 1);
            }
            ENDHLSL
        }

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
            float4 Vert(Vertex v) : SV_POSITION
            {
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(v.at), float3(v.uv.y, v.uv2), _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
