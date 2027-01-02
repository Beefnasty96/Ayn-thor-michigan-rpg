// Guns (guns.gdshader, gun.gdshader). The ones that can be changed have a colour for every face, in sRGB; uv.x says what it is made of (0.1 metal, 0.3 plastic, 0.5 wood, 0.7 what glows, 0.9 a pane, which is left out), uv.y how rough it is.
// _PAINTED: the 1911, which has pictures: colour, and the relief in red and green with the roughness in blue.
// _INHAND: in the player's hands in first person, drawn in front of everything. _Studio: on the guns page, where it is always day.
Shader "Michigan/Gun"
{
    Properties { [NoScaleOffset] _Paint ("Colour", 2D) = "white" {} [NoScaleOffset] _Relief ("Relief and roughness", 2D) = "gray" {} _Plastic ("Paint of the plastic", Vector) = (0.2, 0.198, 0.196, 1) _Studio ("Always day", Float) = 0 }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Off
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_vertex _ _INHAND
            #pragma multi_compile _ _PAINTED
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float4 _Plastic;
                float _Studio;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            TEXTURE2D(_Paint); SAMPLER(sampler_Paint); TEXTURE2D(_Relief); SAMPLER(sampler_Relief);
            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 along : TANGENT; float4 color : COLOR; float2 uv : TEXCOORD0; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; float3 normal : TEXCOORD2; float4 along : TEXCOORD3; float3 color : TEXCOORD4; };

            Pixel Vert(Vertex v)
            {
                Pixel o; o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world); o.uv = v.uv; o.normal = TransformObjectToWorldDir(v.normal);
                #ifdef _PAINTED
                o.along = float4(TransformObjectToWorldDir(v.along.xyz), v.along.w); o.color = 1;
                #else
                o.along = float4(1, 0, 0, 1); o.color = v.color.rgb;
                #endif
                #ifdef _INHAND
                o.clip.z = o.clip.w * 0.9 + o.clip.z * 0.02;
                #endif
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye); toEye /= max(away, 1e-4); float3 n = normalize(i.normal), c, glow = 0; float metal, rough;
                #ifdef _PAINTED
                float3 r = SAMPLE_TEXTURE2D(_Relief, sampler_Relief, i.uv).rgb; c = SAMPLE_TEXTURE2D(_Paint, sampler_Paint, i.uv).rgb; float2 uv = float2(i.uv.x, 1.0 - i.uv.y);      // (as in Godot, from the top)
                metal = uv.x > 0.492 && uv.x < 0.73 && frac(uv.y / 0.498) > 0.31 ? 0.0 : 0.45; rough = r.b;
                float3 t = normalize(i.along.xyz - n * dot(n, i.along.xyz)), b = cross(n, t) * i.along.w; float2 bump = (r.rg * 2.0 - 1.0) * 0.8; n = normalize(n + t * bump.x + b * bump.y);
                #else
                clip(0.8 - i.uv.x); c = i.color; if (i.uv.x > 0.2 && i.uv.x < 0.4) c *= _Plastic.rgb / float3(0.200, 0.198, 0.196);
                c = pow(saturate(c), 2.2); metal = i.uv.x < 0.2 ? 0.35 : 0.0; rough = i.uv.y; if (i.uv.x > 0.6) glow = c * 0.8;
                #endif
                n = dot(n, toEye) < -0.2 ? -n : n; float a = max(rough * rough, 0.02); float3 f0 = lerp(0.036, c, metal), way, sun, fill;
                if (_Studio > 0.5) { way = normalize(float3(0.5, 0.78, -0.37)); sun = 1.5; fill = lerp(float3(0.30, 0.31, 0.34), float3(0.72, 0.76, 0.83), n.y * 0.5 + 0.5); }
                else { Light s = GetMainLight(TransformWorldToShadowCoord(i.world)); way = s.direction; sun = s.color * lerp(s.shadowAttenuation, 1, GetMainLightShadowFade(i.world)); fill = Ambient(n) + HandLight(i.world, n); }
                float nh = saturate(dot(n, normalize(way + toEye))), d = nh * nh * (a * a - 1.0) + 1.0, straight = saturate(dot(n, way));
                float3 lit = c * (1.0 - metal) * (straight * sun + fill) + f0 * (a * a / (4.0 * d * d + 1e-4)) * straight * sun + f0 * (1.0 - 0.5 * rough) * fill + glow;
                return _Studio > 0.5 ? float4(lit, 1) : float4(Finish(lit, away), 1);
            }
            ENDHLSL
        }
    }
}
