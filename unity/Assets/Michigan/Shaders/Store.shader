// The outside of the chains' stores (mcfatface.gdshader): the furniture's textures in the sun, and signs that glow. Corners as in Furniture.shader.
Shader "Michigan/Store"
{
    Properties { [NoScaleOffset] _Skin ("Furniture textures", 2DArray) = "" {} [NoScaleOffset] _Cover ("Small covers and prints", 2DArray) = "" {} }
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
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "Skins.hlsl"
            #include "Covers.hlsl"
            TEXTURE2D_ARRAY(_Skin); SAMPLER(sampler_Skin); TEXTURE2D_ARRAY(_Cover); SAMPLER(sampler_Cover);

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 normal : TEXCOORD2;
                nointerpolation float4 tint : TEXCOORD3;       // ... and how much of its own light it has
                nointerpolation float4 skin : TEXCOORD4;       // 1 / size, roughness, layer: from 1000 on one of the other sheet
            };

            // The logo, the name, the menus and the letter boards have lamps inside.
            float Lit(int k)
            {
                if (k >= 102 && k <= 112 || k == 189 || k >= 256 && k <= 265 || k >= 288 && k <= 297 || k >= 321 && k <= 331 || k >= 240 && k <= 247 || k >= 357 && k <= 365 || k >= 389 && k <= 394) return 0.42;
                return k >= 127 && k <= 131 || k >= 190 && k <= 194 || k >= 216 && k <= 220 ? 0.12 : 0.0;
            }

            Pixel Vert(Vertex v)
            {
                Pixel o; o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world); o.normal = v.normal; o.uv = v.uv;
                int layer = SkinOf(v.color); float3 s = SKIN(layer); float lit = Lit(layer);
                o.skin = float4(1.0 / s.xy, s.z, layer);
                o.tint = float4(lit > 0.0 || layer >= 113 ? 0.5 : v.color.rgb, lit);                // (those have their own colors)
                if (v.color.a > 0.998) { int k = min((int)(v.color.r * 255.0 + 0.5), COVERS - 1); o.skin = float4(1, 1, COVER[k].z, 1000 + k); o.tint = float4(v.color.ggg * 0.5, COVER[k].x); }
                return o;
            }

            // No texture of the world is sharper than 48 pixels per foot: see Furniture.shader.
            float2 AtMost48(float2 d, float3 world) { return d * max(1.0, 0.00635 / max(length(world), 1e-6)); }

            float4 Frag(Pixel i, bool front : SV_IsFrontFace) : SV_Target
            {
                float2 dx = AtMost48(ddx(i.uv), ddx(i.world)) * i.skin.xy, dy = AtMost48(ddy(i.uv), ddy(i.world)) * i.skin.xy; float3 c;
                if (i.skin.w > 999.5) c = SAMPLE_TEXTURE2D_ARRAY_GRAD(_Cover, sampler_Cover, i.uv, i.skin.w - 1000.0, dx, dy).rgb;
                else c = SAMPLE_TEXTURE2D_ARRAY_GRAD(_Skin, sampler_Skin, i.uv * i.skin.xy, i.skin.w, dx, dy).rgb;
                c = pow(saturate(c * i.tint.rgb * 2.0), 2.2);
                float3 n = normalize(i.normal) * (front ? 1.0 : -1.0), toEye = GetCameraPositionWS() - i.world; float away = length(toEye), rough = clamp(i.skin.z + 0.15, 0.3, 1.0);
                toEye /= away;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = c * (Sun(n, toEye, sun.direction, sun.color, shadow, rough) + Ambient(n) + HandLight(i.world, n) + i.tint.w);
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, rough, 0.3) + SkyOn(n, toEye, rough, 0.3);
                return float4(Finish(light, away), 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Shadow"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            Cull Off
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
