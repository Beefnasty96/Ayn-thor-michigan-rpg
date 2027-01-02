// Puffs of blood and dust, and the marks of bullets and edges: soft round spots, never lit (bullets.gd, _dot).
//   uv: across the spot, -1 to 1; kind: 0 a puff, 1 a hole with its chipped edge
Shader "Michigan/Puff"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha ZWrite Off Cull Off Offset -1, -1
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Look.hlsl"
            struct In { float3 at : POSITION; half4 color : COLOR; float3 uv : TEXCOORD0; };
            struct Out { float4 at : SV_POSITION; half4 color : COLOR; float3 uv : TEXCOORD0; float3 world : TEXCOORD1; };
            Out vert(In i) { Out o; o.world = TransformObjectToWorld(i.at); o.at = TransformWorldToHClip(o.world); o.color = i.color; o.uv = i.uv; return o; }
            half4 frag(Out i) : SV_Target
            {
                float a = atan2(i.uv.y, i.uv.x), r = length(i.uv.xy) * (1.0 + 0.12 * sin(a * 5.0) + 0.07 * sin(a * 11.0 + 1.0)); float4 c = i.color;
                if (i.uv.z > 0.5) { float core = 1.0 - smoothstep(0.17, 0.24, r), chip = (1.0 - smoothstep(0.4, 0.75, r)) * 0.55; c = float4(lerp(float3(0.17, 0.155, 0.133), float3(0.0015, 0.0015, 0.0015), core), max(core, chip)); }
                else c.a *= 1.0 - smoothstep(0.2, 0.95, r);
                return float4(Finish(c.rgb, length(GetCameraPositionWS() - i.world)), c.a);
            }
            ENDHLSL
        }
    }
}
