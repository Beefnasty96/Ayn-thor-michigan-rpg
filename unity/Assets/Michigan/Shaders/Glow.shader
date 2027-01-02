// What burns at a muzzle, and the light of a laser: the colour of the corners, added to what is behind it.
Shader "Michigan/Glow"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent+20" }
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            Cull Off ZWrite Off Blend One One
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_vertex _ _INHAND
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Color.hlsl"
            struct Vertex { float3 at : POSITION; float4 color : COLOR; };
            struct Pixel { float4 clip : SV_POSITION; float4 color : TEXCOORD0; };
            Pixel Vert(Vertex v)
            {
                Pixel o; o.clip = TransformObjectToHClip(v.at); o.color = v.color;
                #ifdef _INHAND
                o.clip.z = o.clip.w * 0.93 + o.clip.z * 0.02;
                #endif
                return o;
            }
            float4 Frag(Pixel i) : SV_Target { return float4(SRGBToLinear(i.color.rgb) * i.color.a, 0); }
            ENDHLSL
        }
    }
}
