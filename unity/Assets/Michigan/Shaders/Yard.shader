// What stands in front yards (yard.gdshader). color.rgb = the colour of a face, color.a: how much of the tint of the single thing it takes.
// uv.y = metres it moves in the wind. Tint: a = a number of its own.
Shader "Michigan/Yard"
{
    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    #include "KitPart.hlsl"
    struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; uint number : SV_InstanceID; };
    float3 Place(KitPart k, Vertex v)
    {
        float t = _Time.y * 1.7 + k.tint.a * 40.0;
        v.at.xz += v.uv.y * float2(sin(t), cos(t * 0.8)) * 0.6;
        return KitRoot(k) + KitTurn(k, v.at);
    }
    ENDHLSL

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"

            struct Pixel { float4 clip : SV_POSITION; float3 world : TEXCOORD0; nointerpolation float3 normal : TEXCOORD1; nointerpolation float3 paint : TEXCOORD2; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                KitPart k = _Parts[_First + v.number];
                o.world = Place(k, v); o.clip = TransformWorldToHClip(o.world);
                float3 n = KitTurn(k, v.normal);
                o.normal = n / max(length(n), 1e-4);
                o.paint = FromSRGB(v.color.rgb * lerp(1.0, k.tint.rgb, v.color.a)) * 0.85;
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye);
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                return float4(Finish(i.paint * (Sun(i.normal, toEye / away, sun.direction, sun.color, shadow, 0.9) + Ambient(i.normal)), away), 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Shadow"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            float4 Vert(Vertex v) : SV_POSITION
            {
                KitPart k = _Parts[_First + v.number]; float3 n = KitTurn(k, v.normal);
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(Place(k, v), n / max(length(n), 1e-4), _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
