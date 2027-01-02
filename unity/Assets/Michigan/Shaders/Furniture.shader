// Furniture (furniture.gdshader). color.rgb = tint (sRGB), color.a = texture (Skins.hlsl), uv = meters along and up the surface.
//   _CELLAR: in a basement, lit by its lamps.
Shader "Michigan/Furniture"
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
            #pragma shader_feature_local _ _CELLAR
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
                #include "CellarVars.hlsl"
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "Skins.hlsl"
            #include "Covers.hlsl"
            #include "CellarLight.hlsl"
            TEXTURE2D_ARRAY(_Skin); SAMPLER(sampler_Skin); TEXTURE2D_ARRAY(_Cover); SAMPLER(sampler_Cover);

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float3 uv : TEXCOORD0;                         // z: how much of its own light it has, above 1: a lamp
                float3 world : TEXCOORD1;
                float3 normal : TEXCOORD2;
                float3 tint : TEXCOORD3;
                nointerpolation float4 skin : TEXCOORD4;       // 1 / size, roughness, layer
            #ifdef _CELLAR
                float3 place : TEXCOORD5;
            #endif
            };

            Pixel Vert(Vertex v)
            {
                Pixel o = (Pixel)0;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                int layer = SkinOf(v.color); float3 s = SKIN[layer];
                o.normal = v.normal; o.tint = v.color.rgb; o.uv = float3(v.uv, layer == 189 ? 2.0 : GlowOf(layer));
                o.skin = float4(1.0 / s.xy, s.z, layer);
                // An alpha of 1: a picture from the other sheet, red says which, green how bright.
                if (v.color.a > 0.998) { int k = min((int)(v.color.r * 255.0 + 0.5), COVERS - 1); o.skin = float4(1, 1, COVER[k].z, 1000 + k); o.uv.z = COVER[k].y; }
            #ifdef _CELLAR
                o.place = float3(v.at.x, v.at.y, 1000.0 - v.at.z);
            #endif
                return o;
            }

            // No texture of the world is sharper than 48 pixels per foot; furniture and prints are stretched to many sizes, so theirs are held back:
            // a step shorter than 1/48 foot counts as one of 1/48 foot, which takes a coarser picture up close.
            float2 AtMost48(float2 d, float3 world) { return d * max(1.0, 0.00635 / max(length(world), 1e-6)); }

            float4 Frag(Pixel i, bool front : SV_IsFrontFace) : SV_Target
            {
                float2 dx = AtMost48(ddx(i.uv.xy), ddx(i.world)) * i.skin.xy, dy = AtMost48(ddy(i.uv.xy), ddy(i.world)) * i.skin.xy;
                // Its alpha is how much the tint applies.
                float4 tex; float3 c;
                if (i.skin.w > 999.5) c = SAMPLE_TEXTURE2D_ARRAY_GRAD(_Cover, sampler_Cover, i.uv.xy, i.skin.w - 1000.0, dx, dy).rgb * i.tint.g;
                else { tex = SAMPLE_TEXTURE2D_ARRAY_GRAD(_Skin, sampler_Skin, i.uv.xy * i.skin.xy, i.skin.w, dx, dy); c = lerp(tex.rgb, i.tint * tex.rgb * 2.0, tex.a); }
                float3 n = normalize(i.normal) * (front ? 1.0 : -1.0);
                c = lerp(dot(c, float3(0.3, 0.59, 0.11)).xxx, c, 0.9);
                float3 albedo = pow(saturate(c), 2.2), toEye = GetCameraPositionWS() - i.world, light; float away = length(toEye);
            #ifdef _CELLAR
                light = CellarLight(i.place, float3(n.x, n.y, -n.z)) * (front ? 1.0 : 0.55) * albedo;
            #else
                // The light of the rooms. Insides (back faces) are in the dark; sides are told apart by their light.
                float base = n.y > 0.0 ? lerp(0.76, 1.0, n.y) : lerp(0.76, 0.42, -n.y);
                if (!front) base *= 0.55;
                light = albedo * float3(1.0, 0.93, 0.82) * base * (1.0 + 0.22 * dot(n, float3(0.848, 0.0, -0.530)));
                Light sun = GetMainLight();
                if (dot(n, sun.direction) > 0.0)
                {
                    float shadow = lerp(MainLightRealtimeShadow(TransformWorldToShadowCoord(i.world - sun.direction * 1.2)), 1, GetMainLightShadowFade(i.world)) * (1.0 - GetMainLightShadowFade(i.world));
                    light += albedo * Sun(n, toEye / away, sun.direction, sun.color, shadow, i.skin.z);
                }
            #endif
                light += albedo * HandLight(i.world, n);
                if (i.uv.z > 1.5) light = pow(i.tint, 2.2) * float3(1.0, 0.98, 0.93);
                else light = lerp(light, albedo, i.uv.z);
                return float4(Finish(light, away), 1);
            }
            ENDHLSL
        }
    }
}
