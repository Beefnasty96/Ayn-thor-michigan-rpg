// Panels of fences and the parts of gutters, decks, steps and power poles (fence.gdshader). Tint: its colour, alpha: surface layer.
Shader "Michigan/Fence"
{
    Properties { [NoScaleOffset] _Surface ("Surface textures", 2DArray) = "" {} }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    CBUFFER_START(UnityPerMaterial)
        float _Unused;
    CBUFFER_END
    #include "KitPart.hlsl"
    struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 off : TEXCOORD1; uint number : SV_InstanceID; };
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
            #include "SurfaceTex.hlsl"

            static const int POST = 1, STONE_PART = 3, BOARDS = 5;    // the grain runs up; caps, concrete and iron: not in the fence's own colour

            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 normal : TEXCOORD2;
                nointerpolation float3 tint : TEXCOORD3;
                nointerpolation int2 kind : TEXCOORD4;                // surface layer, part
                nointerpolation float3 size : TEXCOORD5;
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                KitPart k = _Parts[_First + v.number];
                int part = (int)(v.uv.y + 0.5); float3 at;
                float3 place = KitStretch(k, v.at, v.off, part, at), side = abs(v.normal);
                o.world = KitRoot(k) + KitTurn(k, place);
                o.clip = TransformWorldToHClip(o.world);
                o.normal = KitTurn(k, v.normal);
                float2 uv = side.z > max(side.x, side.y) ? at.xy : side.x > side.y ? at.zy : at.xz;
                o.uv = part == POST ? uv.yx : uv;
                int layer = v.uv.x < 0.5 ? LayerOf(k.tint.a) : (int)(v.uv.x + 0.5);
                o.tint = part == STONE_PART ? (layer == S_CONCRETE_OLD ? float3(0.62, 0.61, 0.58) : float3(0.16, 0.16, 0.17)) : k.tint.rgb;
                o.kind = int2(layer, part); o.size = SURFACE[layer];
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 c = SurfaceAt(i.kind.x, i.size.xy, i.tint, i.uv, ddx(i.uv), ddy(i.uv));
                if (i.kind.y == BOARDS && i.kind.x == S_F_PLASTIC)
                {
                    // Tongue and groove.
                    float w = fwidth(i.uv.x), groove = abs(frac(i.uv.x / 0.15) - 0.5) * 0.15;
                    c *= 1.0 - 0.30 * (1.0 - smoothstep(0.004, 0.004 + w, 0.075 - groove)) * saturate(0.02 / w);
                }
                c = FromSRGB(saturate(c)) * 0.85;
                float3 toEye = GetCameraPositionWS() - i.world, n = normalize(i.normal); float away = length(toEye), rough = i.size.z;
                toEye /= away;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = c * (Sun(n, toEye, sun.direction, sun.color, shadow, rough) + Ambient(n));
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, rough, 0.25) + SkyOn(n, toEye, rough, 0.25);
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
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            float4 Vert(Vertex v) : SV_POSITION
            {
                KitPart k = _Parts[_First + v.number];
                int part = (int)(v.uv.y + 0.5); float3 at, place = KitStretch(k, v.at, v.off, part, at), n = KitTurn(k, v.normal);
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(KitRoot(k) + KitTurn(k, place), n / max(length(n), 1e-4), _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
