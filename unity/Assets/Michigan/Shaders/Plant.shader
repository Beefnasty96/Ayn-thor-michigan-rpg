// Garden plants and hedges, made of cards with pictures (plant_kit.gd), lit like the trees (plant.gdshader).
//   _HEDGE     a panel of a hedge, stretched like those of fences; off = metres off the stretched place, and 1 for what is only at its end
// color.rgb = the colour of what is grey in the picture, .a = how much of the colour of the single plant it takes.
// uv2.x = picture + metres it moves in the wind, uv2.y = 2 * (choices + 16 * pictures from one choice to the next) + how light it is
// there. Tint = the plant's colour, and which of the choices it is (0 to 1).
Shader "Michigan/Plant"
{
    Properties { [NoScaleOffset] _Plants ("Plants", 2DArray) = "" {} }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    CBUFFER_START(UnityPerMaterial)
        float _Unused;
    CBUFFER_END
    #include "KitPart.hlsl"
    TEXTURE2D_ARRAY(_Plants); SAMPLER(sampler_Plants);
    struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float3 off : TEXCOORD2; uint number : SV_InstanceID; };

    // The place in the scene and the picture.
    float3 Place(KitPart k, Vertex v, out float3 picture, out float3 own, out float shade, out float when)
    {
        int code = (int)(v.uv2.y * 0.5);
        shade = v.uv2.y - 2.0 * code;
        float sway = frac(v.uv2.x), layer = floor(v.uv2.x), chance; float3 root = KitRoot(k), at = v.at;
        #ifdef _HEDGE
            // Twigs keep their size.
            float2 size = k.more.xy;
            at.xy += v.off.xy / size;
            if (v.off.z > 0.5 && k.more.w < 0.5) at = 0;
            own = v.color.rgb * k.tint.rgb;
            chance = frac(root.x * 0.37 - root.z * 0.71);
        #else
            own = lerp(1.0, k.tint.rgb, v.color.a) * v.color.rgb;
            chance = min(k.tint.a, 0.999);
        #endif
        layer += floor(chance * (code & 15)) * (code >> 4);
        when = frac(root.x * 0.31 - root.z * 0.47);
        float t = _Time.y * 1.7 + root.x * 0.16 - root.z * 0.21, gust = 0.55 + 0.45 * sin(t * 0.37);
        #ifdef _HEDGE
            float3 still = root + KitTurn(k, at);
            at += float3(sin(t + still.x * 7.0) / size.x, 0.0, cos(t * 0.83 - still.z * 9.0)) * (sway * 0.25 * gust);
        #else
            at.xz += (float2(sin(t + when * 9.0) + 0.6, cos(t * 0.83 + when * 14.0))) * (sway * 0.30 * gust);
        #endif
        picture = float3(v.uv.x, 1.0 - v.uv.y, layer);
        return root + KitTurn(k, at);
    }
    ENDHLSL

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }
        Cull Off

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma shader_feature_local _HEDGE
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "TreeLight.hlsl"

            struct Pixel
            {
                float4 clip : SV_POSITION;
                float3 picture : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 tint : TEXCOORD2;
                float3 sky : TEXCOORD3;
                float3 sun : TEXCOORD4;
                float2 look : TEXCOORD5;                 // what is thinner than this is a gap; how light things with a colour of their own are
            };

            Pixel Vert(Vertex v)
            {
                Pixel o; float shade, when;
                KitPart k = _Parts[_First + v.number];
                o.world = Place(k, v, o.picture, o.tint, shade, when);
                o.clip = TransformWorldToHClip(o.world);
                float3 view = o.world - GetCameraPositionWS(), n = normalize(KitTurn(k, v.normal)); float far = length(view);
                o.sky = TreeSky(n, shade);
                // In the shadow of houses it is darker than the trees' light has it.
                o.sun = TreeSun(n, shade, view / max(far, 0.01), _MainLightPosition.xyz) + 0.38 * o.sky;
                o.sky *= 0.62;
                // Coarser mipmaps are thinner: the limit goes down with them.
                o.look = float2(lerp(0.45, 0.22, saturate(far / 30.0)), 0.90 + 0.22 * when);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float4 c = SAMPLE_TEXTURE2D_ARRAY(_Plants, sampler_Plants, i.picture.xy, i.picture.z);
                clip(c.a - i.look.x);
                // (The picture is linear here.) Grey takes the colour of the plant.
                float3 p = LinearToSRGB(c.rgb); float top = max(p.r, max(p.g, p.b)), grey = 1.0 - smoothstep(0.13, 0.26, (top - min(p.r, min(p.g, p.b))) / max(top, 0.01));
                p = FromSRGB(saturate(p * lerp(i.look.y, i.tint * 1.70, grey)));
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                return float4(saturate(Filmic(p * (i.sky + i.sun * shadow))), 1);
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
            #pragma shader_feature_local _HEDGE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            struct Pixel { float4 clip : SV_POSITION; float3 picture : TEXCOORD0; };
            Pixel Vert(Vertex v)
            {
                Pixel o; float3 own; float shade, when;
                float3 at = Place(_Parts[_First + v.number], v, o.picture, own, shade, when);
                o.clip = ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(at, _LightDirection, _LightDirection)));
                return o;
            }
            float4 Frag(Pixel i) : SV_Target { clip(SAMPLE_TEXTURE2D_ARRAY(_Plants, sampler_Plants, i.picture.xy, i.picture.z).a - 0.4); return 0; }
            ENDHLSL
        }
    }
}
