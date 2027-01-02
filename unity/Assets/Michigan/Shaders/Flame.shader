// Flames, glowing coils and steam: coloured by corner, never lit, seen from both sides.
Shader "Michigan/Flame"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "Queue" = "Transparent" "RenderType" = "Transparent" }
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha ZWrite Off Cull Off
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            struct In { float3 at : POSITION; half4 color : COLOR; };
            struct Out { float4 at : SV_POSITION; half4 color : COLOR; };
            Out vert(In i) { Out o; o.at = TransformObjectToHClip(i.at); o.color = i.color; return o; }
            half4 frag(Out i) : SV_Target { return i.color; }
            ENDHLSL
        }
    }
}
