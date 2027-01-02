// Zombies with their clothes, all in one: the skin's painted picture and small pictures of the clothes, lit softly. Draws both sides, for
// hair and open jackets. Every triangle is lit as the flat facet it is. (character.gdshader. Wounds come with the fighting.)
//   at, uv (the skin's picture), uv2 (the piece's own), piece = (picture of the clothes: low byte; high byte, + 16: it hangs free of the
//   skin; how worn; a number of its own), bones and how much they count.
Shader "Michigan/Zombie"
{
    Properties
    {
        [NoScaleOffset] _Skins ("Skins", 2DArray) = "" {}
        [NoScaleOffset] _Clothes ("Clothes", 2DArray) = "" {}
        [NoScaleOffset] _Wear ("How clothes get old: red tears, green blood, blue dirt", 2D) = "black" {}
    }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    struct Row3 { float4 x, y, z; };
    StructuredBuffer<Row3> _Bones;                           // places in the scene, 37 for each body (ZombieBodies)
    int _First;
    float _Skin;
    struct Vertex { float3 at : POSITION; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 piece : TEXCOORD2; uint4 bones : TEXCOORD3; float4 much : TEXCOORD4; uint number : SV_InstanceID; };

    float3 Bend(Vertex v)
    {
        uint first = _First + v.number * 37; float4 p = float4(v.at, 1); float3 at = 0;
        [unroll] for (int k = 0; k < 4; k++)
        {
            if (k > 0 && v.much[k] <= 0) break;
            Row3 b = _Bones[first + v.bones[k]];
            at += v.much[k] * float3(dot(b.x, p), dot(b.y, p), dot(b.z, p));
        }
        return at;
    }
    ENDHLSL

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        Cull Off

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
            TEXTURE2D_ARRAY(_Skins); SAMPLER(sampler_Skins);
            TEXTURE2D_ARRAY(_Clothes); SAMPLER(sampler_Clothes);
            TEXTURE2D(_Wear); SAMPLER(sampler_Wear);

            struct Pixel
            {
                float4 clip : SV_POSITION;
                float4 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                nointerpolation float4 piece : TEXCOORD2;    // which picture (4095 is skin), does it hang free, how worn, a number of its own
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = Bend(v); o.clip = TransformWorldToHClip(o.world);
                o.uv = float4(v.uv, v.uv2);
                float high = floor(v.piece.y * 255.0 + 0.5), loose = step(15.5, high);
                o.piece = float4(floor(v.piece.x * 255.0 + 0.5) + (high - loose * 16.0) * 256.0, loose, v.piece.zw);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float worn = i.piece.z;
                // (Pictures begin at the top in Godot, at the bottom here.)
                float3 body = SAMPLE_TEXTURE2D_ARRAY(_Skins, sampler_Skins, float2(i.uv.x, 1.0 - i.uv.y), _Skin).rgb;
                float3 cloth = SAMPLE_TEXTURE2D_ARRAY(_Clothes, sampler_Clothes, float2(i.uv.z, 1.0 - i.uv.w), min(i.piece.x, 2047.0)).rgb;
                // Holes show the skin, so what hangs free only gets dirty.
                float2 w = (i.piece.y > 0.5 ? i.uv.zw : i.uv.xy * 3.0) + float2(i.piece.w, i.piece.w * 7.0);
                float3 old = SAMPLE_TEXTURE2D(_Wear, sampler_Wear, float2(w.x, 1.0 - w.y)).rgb;
                cloth = lerp(cloth, float3(0.115, 0.085, 0.055), smoothstep(1.0 - worn * 0.9, 1.6 - worn * 0.5, old.b) * 0.8);
                cloth = lerp(cloth, float3(0.075, 0.008, 0.007), smoothstep(1.02 - worn * 0.24, 1.08 - worn * 0.22, old.g) * 0.85);
                float torn = old.r - (1.01 - worn * 0.13);
                cloth *= 1.0 - 0.55 * smoothstep(-0.05, 0.0, torn) * (1.0 - i.piece.y);
                float skin = max(step(4094.5, i.piece.x), step(0.0, torn) * (1.0 - i.piece.y) * step(0.01, worn));
                float3 c = lerp(cloth, body, skin);

                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye);
                float3 n = normalize(cross(ddx(i.world), ddy(i.world)));
                n = dot(n, toEye) < 0.0 ? -n : n;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                // Light that goes a little round the edges (diffuse_lambert_wrap, for a roughness of 0.9).
                float3 light = max(0.0, (dot(n, sun.direction) + 0.9) / (1.9 * 1.9)) * shadow * sun.color;
                return float4(Finish(c * (light + Ambient(n) + HandLight(i.world, n)), away), 1);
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
            float4 Vert(Vertex v) : SV_POSITION { return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(Bend(v), _LightDirection, _LightDirection))); }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
