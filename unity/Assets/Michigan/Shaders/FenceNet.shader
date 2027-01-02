// What one sees through in a fence panel: chain link, the bars of an iron fence, farm wire (fence_mesh.gdshader).
// Every pixel gets the share of it that is wire, so it neither flickers nor vanishes far away.
Shader "Michigan/FenceNet"
{
    Properties { _Pattern ("0 chain link, 1 iron bars, 2 farm wire", Float) = 0 }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Pattern;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "KitPart.hlsl"

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 off : TEXCOORD1; uint number : SV_InstanceID; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float3 at : TEXCOORD0;                                // metres along, metres up, the way round a coil of razor wire
                float3 world : TEXCOORD1;
                nointerpolation float3 normal : TEXCOORD2;
                nointerpolation float3 tint : TEXCOORD3;
                nointerpolation float2 kind : TEXCOORD4;              // height, 3: a coil
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                KitPart k = _Parts[_First + v.number];
                float3 place = v.at; place.xy += v.off / k.more.xy;
                o.world = KitRoot(k) + KitTurn(k, place);
                o.clip = TransformWorldToHClip(o.world);
                o.normal = KitTurn(k, v.normal);
                o.at = float3(place.x * k.more.x + k.more.z, place.y * k.more.y, v.uv.x);
                o.tint = k.tint.rgb; o.kind = float2(k.more.y, v.uv.y);
                return o;
            }

            float Whole(float t, float duty) { return floor(t) * duty + min(frac(t), duty); }

            // How much of x +- w / 2 lies on lines of half width r at every multiple of `every`.
            float Lines(float x, float every, float r, float w)
            {
                float duty = 2.0 * r / every;
                return (Whole((x + w * 0.5 + r) / every, duty) - Whole((x - w * 0.5 + r) / every, duty)) * every / w;
            }

            float Wide(float x) { return max(fwidth(x), 1e-4); }

            float4 Frag(Pixel i, bool front : SV_IsFrontFace) : SV_Target
            {
                float2 at = i.at.xy, w = max(fwidth(at), 1e-4);
                float a, high = i.kind.x; float3 n = normalize(i.normal);
                if (i.kind.y > 2.5)
                {
                    // Two springs, one turned the other way, with blades on them.
                    float blade = 0.007 + 0.012 * step(0.45, frac(i.at.z * 26.0)), s = 0.26, d0 = at.x + s * i.at.z, d1 = at.x - s * i.at.z + 0.09;
                    a = 1.0 - (1.0 - Lines(d0, s, blade, Wide(d0))) * (1.0 - Lines(d1, s, blade, Wide(d1)));
                    n = front ? n : -n;
                }
                else if (_Pattern < 0.5)
                {
                    // Diamonds of 5.7 cm.
                    float d0 = at.x + at.y, d1 = at.x - at.y, s = 0.0806;
                    a = 1.0 - (1.0 - Lines(d0, s, 0.0036, Wide(d0))) * (1.0 - Lines(d1, s, 0.0036, Wide(d1)));
                }
                else if (_Pattern < 1.5)
                    a = Lines(at.x, 0.115, max(0.0085 * saturate((high - at.y) / 0.05), 1e-4), w.x);
                else
                {
                    const float r = 0.0016;
                    float up = Lines(at.x, 0.16, r, w.x) * step(at.y, high * 0.86), along = Lines(at.y, high * 0.86 / 6.0, r, w.y) * step(at.y, high * 0.89);
                    a = 1.0 - (1.0 - up) * (1.0 - along) * (1.0 - Lines(at.y - high * 0.98, 10.0, 0.0035, w.y));
                }
                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye);
                toEye /= away;
                // The net is seen from both sides, and round wires catch the light from above whichever way the fence runs.
                if (i.kind.y < 2.5 && dot(n, toEye) < 0) n = -n;
                n = normalize(n + float3(0, 0.6, 0));
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = FromSRGB(i.tint) * 0.9 * (Sun(n, toEye, sun.direction, sun.color, shadow, 0.5) + Ambient(n));
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, 0.5, 0.4) + SkyOn(n, toEye, 0.5, 0.4);
                return float4(Finish(light, away), saturate(a));
            }
            ENDHLSL
        }
    }
}
