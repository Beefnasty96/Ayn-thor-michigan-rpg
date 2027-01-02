// The fire axe, the shovel, the pry bar and the pickaxe (axe.gdshader): colour, and a picture with the relief in red and green and the roughness in blue.
// _INHAND: in the player's hands in first person, drawn in front of everything, so that it never sticks into walls.
Shader "Michigan/HandTool"
{
    Properties { [NoScaleOffset] _Paint ("Colour", 2D) = "white" {} [NoScaleOffset] _Relief ("Relief and roughness", 2D) = "gray" {} _Blood ("Blood on it", Float) = 0 }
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
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Blood;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            TEXTURE2D(_Paint); SAMPLER(sampler_Paint); TEXTURE2D(_Relief); SAMPLER(sampler_Relief);
            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 along : TANGENT; float2 uv : TEXCOORD0; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 world : TEXCOORD1; float3 normal : TEXCOORD2; float4 along : TEXCOORD3; };

            Pixel Vert(Vertex v)
            {
                Pixel o; o.world = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(o.world); o.uv = v.uv; o.normal = TransformObjectToWorldDir(v.normal); o.along = float4(TransformObjectToWorldDir(v.along.xyz), v.along.w);
                #ifdef _INHAND
                o.clip.z = o.clip.w * 0.9 + o.clip.z * 0.02;
                #endif
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 r = SAMPLE_TEXTURE2D(_Relief, sampler_Relief, i.uv).rgb, c = SAMPLE_TEXTURE2D(_Paint, sampler_Paint, i.uv).rgb;
                float3 srgb = LinearToSRGB(c); float2 uv = float2(i.uv.x, 1.0 - i.uv.y);               // (as in Godot, from the top)
                float wood = step(0.505, uv.y), bare = (1.0 - wood) * (1.0 - smoothstep(0.05, 0.2, c.r - c.g));
                // Blood spreads from the edge, in runs and drops.
                float runs = sin(uv.y * 61.0) * 0.05 + sin(uv.y * 143.0 + 1.7) * 0.03 + sin(uv.x * 97.0 + uv.y * 211.0) * 0.03;
                float wet = (1.0 - wood) * smoothstep(0.0, 0.02, uv.x + runs - lerp(0.97, 0.66, _Blood)) * step(0.001, _Blood);
                c = lerp(c, float3(0.022, 0.0007, 0.0007), wet * 0.92);
                float metal = 0.6 * bare * (1.0 - wet), rough = lerp(r.b, 0.22, wet);

                float3 toEye = GetCameraPositionWS() - i.world; float away = length(toEye); toEye /= max(away, 1e-4);
                float3 n = normalize(i.normal), t = normalize(i.along.xyz - n * dot(n, i.along.xyz)), b = cross(n, t) * i.along.w; float2 bump = (r.rg * 2.0 - 1.0) * 0.8;
                n = normalize(n + t * bump.x + b * bump.y); n = dot(n, toEye) < -0.2 ? -n : n;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world)); float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 fill = Ambient(n) + HandLight(i.world, n), lit = c * (1.0 - metal) * (saturate(dot(n, sun.direction)) * shadow * sun.color + fill);
                float a = max(rough * rough, 0.02), nh = saturate(dot(n, normalize(sun.direction + toEye))), d = nh * nh * (a * a - 1.0) + 1.0; float3 f0 = lerp(0.036, c, metal);
                lit += f0 * (a * a / (4.0 * d * d + 1e-4)) * saturate(dot(n, sun.direction)) * shadow * sun.color + f0 * (1.0 - 0.5 * rough) * fill;
                return float4(Finish(lit, away), 1);
            }
            ENDHLSL
        }
    }
}
