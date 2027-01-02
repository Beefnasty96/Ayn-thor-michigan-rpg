// Wooden walkways (boardwalk.gdshader, BoardwalkMesh.cs).
//   color.rgb = the wood in sRGB, color.a = 1 a deck of boards, 0.5 a tread of two boards, 0 plain
//   uv = meters across the walk, meters along it
Shader "Michigan/Boardwalk"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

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
            static const float BOARD = 0.145;

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; float3 normal : TEXCOORD2; float4 color : TEXCOORD3; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world);
                o.normal = v.normal; o.uv = v.uv; o.color = v.color;
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 c = i.color.rgb;
                if (i.color.a > 0.25)
                {
                    float px = max(fwidth(i.uv.y), 0.0001), near = 1.0 - smoothstep(0.03, 0.10, px), at = i.uv.y / BOARD, board = floor(at);
                    // Every board has a tone of its own, some are newer.
                    float m = board - 977.0 * floor(board / 977.0), own = frac(sin(m * 12.9898) * 43758.5453);
                    c *= lerp(1.0, 0.88 + 0.22 * own, near);
                    c = lerp(c, float3(0.60, 0.48, 0.34), near * step(0.95, own) * 0.6);
                    // Dark gaps between them, never thinner than a pixel.
                    float away = min(frac(at), 1.0 - frac(at)) * BOARD, wide = max(0.006, px * 0.6), gap = 1.0 - smoothstep(wide * 0.6, wide * 1.3, away);
                    c *= 1.0 - 0.62 * gap * min(1.0, 0.008 / wide);
                    // Worn pale in the middle, where people walk.
                    c *= 1.03 - 0.05 * smoothstep(0.3, 1.4, abs(i.uv.x));
                }
                float3 n = normalize(i.normal), toEye = GetCameraPositionWS() - i.world; float away2 = length(toEye);
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                return float4(Finish(FromSRGB(c) * (Sun(n, toEye / away2, sun.direction, sun.color, shadow, 0.9) + Ambient(n)) + Sheen(n), away2), 1);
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
            float4 Vert(float3 at : POSITION, float3 normal : NORMAL) : SV_POSITION
            {
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(at), normal, _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
