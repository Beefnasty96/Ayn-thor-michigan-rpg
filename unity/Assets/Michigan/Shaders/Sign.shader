// Road signs, traffic lights and house numbers (sign.gdshader, StreetSigns.cs). color = paint in sRGB (alpha below 1: reflecting); the
// picture adds the white.
// uv2 = (lamp, start): lamp 0 none, 1-3 red / yellow / green of the main road, 4-6 of the side road, 7 flashing yellow, 8 flashing red,
// 9 off; start = seconds into the 60 s cycle.
Shader "Michigan/Sign"
{
    Properties { [NoScaleOffset] _Letters ("Lettering", 2D) = "black" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        Cull Off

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
            TEXTURE2D(_Letters); SAMPLER(sampler_Letters);

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; float3 normal : TEXCOORD2; nointerpolation float4 paint : TEXCOORD3; nointerpolation float lit : TEXCOORD4; };

            float LampOn(int lamp, float start)
            {
                if (lamp >= 9) return 0;
                if (lamp >= 7) return step(frac(_Time.y * 0.9 + (lamp == 8 ? 0.5 : 0.0)), 0.5);
                // Each road gets green, 4 s of yellow, then all wait 1.5 s on red.
                float t = frac((_Time.y + start) / 60.0) * 60.0;
                bool side = lamp > 3;
                float from = side ? 31.5 : 0.0, till = side ? 54.5 : 26.0;
                int now = t >= from && t < till ? 3 : t >= till && t < till + 4.0 ? 2 : 1;
                return now == (side ? lamp - 3 : lamp) ? 1.0 : 0.0;
            }

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world);
                o.normal = v.normal; o.uv = float2(v.uv.x, 1.0 - v.uv.y);
                o.paint = float4(FromSRGB(v.color.rgb), v.color.a);
                int lamp = (int)(v.uv2.x + 0.5);
                o.lit = lamp == 0 ? -1.0 : LampOn(lamp, v.uv2.y);
                return o;
            }

            // No texture is sharper than 48 pixels per foot (texel.gdshaderinc).
            float2 AtMost48(float2 d, float3 world) { return d * max(1.0, 0.00635 / max(length(world), 1e-6)); }

            float4 Frag(Pixel i) : SV_Target
            {
                float ink = SAMPLE_TEXTURE2D_GRAD(_Letters, sampler_Letters, i.uv, AtMost48(ddx(i.uv), ddx(i.world)), AtMost48(ddy(i.uv), ddy(i.world))).r;
                float3 c, glow = 0, n = normalize(i.normal), toEye = GetCameraPositionWS() - i.world;
                float away = length(toEye);
                toEye /= away;
                if (i.lit > -0.5) { c = i.paint.rgb * 0.12; glow = i.paint.rgb * i.lit * 2.2; }
                else { c = lerp(i.paint.rgb, 0.86, ink); glow = c * (i.paint.a < 0.75 ? 0.22 : 0.0); }
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = c * (Sun(n, toEye, sun.direction, sun.color, shadow, 0.6) + Ambient(n));
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, 0.6, 0.3) + SkyOn(n, toEye, 0.6, 0.3) + glow;
                return float4(Finish(light, away), 1);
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
