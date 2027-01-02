// The pane of a red dot sight (reticle.gdshader). The dot is as far away as what one shoots at: it stays on the target however the eye moves behind the pane, and where it is depends only on which way the gun points.
Shader "Michigan/Reticle"
{
    Properties { _Round ("Round pane", Float) = 0 _Mark ("0 a dot, 1 a ring with a dot", Float) = 0 }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent+10" }
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            Cull Off ZWrite Off Blend SrcAlpha OneMinusSrcAlpha
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Round, _Mark;
            CBUFFER_END
            struct Vertex { float3 at : POSITION; float2 uv : TEXCOORD0; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; float3 eye : TEXCOORD1; nointerpolation float3 ahead : TEXCOORD2; nointerpolation float3 right : TEXCOORD3; nointerpolation float3 up : TEXCOORD4; };
            Pixel Vert(Vertex v)
            {
                Pixel o; float3 w = TransformObjectToWorld(v.at); o.clip = TransformWorldToHClip(w); o.uv = v.uv; o.eye = w - GetCameraPositionWS(); o.ahead = TransformObjectToWorldDir(float3(0, 0, -1)); o.right = TransformObjectToWorldDir(float3(1, 0, 0)); o.up = TransformObjectToWorldDir(float3(0, 1, 0));
                o.clip.z = o.clip.w * 0.9 + o.clip.z * 0.02; return o;      // as the gun it is on
            }
            float4 Frag(Pixel i) : SV_Target
            {
                clip(_Round > 0.5 ? 0.5 - length(i.uv - 0.5) : 1); float3 d = normalize(i.eye); float2 a = float2(dot(d, i.right), dot(d, i.up)) / max(dot(d, i.ahead), 0.01) * 640.0;      // a little more than thousandths, to be seen on a small screen
                float soft = max(fwidth(a.x), fwidth(a.y)) * 0.8 + 0.02, r = length(a), on = 1.0 - smoothstep(1.5 - soft, 1.5 + soft, r);
                if (_Mark > 0.5) { on = max(on, 1.0 - smoothstep(0.9 - soft, 0.9 + soft, abs(r - 10.0))); on = max(on, (1.0 - smoothstep(0.9 - soft, 0.9 + soft, min(abs(a.x), abs(a.y)))) * step(10.0, r) * step(r, 13.0)); }
                float seen = saturate(on + exp(-r * r * 0.05) * 0.10); return float4(lerp(float3(0.101, 0.171, 0.319), float3(1.0, 0.0100, 0.0039), seen), saturate(seen + 0.05));
            }
            ENDHLSL
        }
    }
}
