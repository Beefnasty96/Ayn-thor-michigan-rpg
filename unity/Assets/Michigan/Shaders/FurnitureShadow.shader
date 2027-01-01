// The soft shadow a piece of furniture leaves on the floor (furniture_shadow.gdshader): color.a = how dark.
Shader "Michigan/FurnitureShadow"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent-10" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            #include "Look.hlsl"

            struct Pixel { float4 clip : SV_POSITION; float dark : TEXCOORD0; };
            Pixel Vert(float3 at : POSITION, float4 color : COLOR) { Pixel o; o.clip = TransformObjectToHClip(at); o.dark = color.a; return o; }
            float4 Frag(Pixel i) : SV_Target { return float4(saturate(Filmic(float3(0.03, 0.025, 0.02))), saturate(i.dark * i.dark * 1.6)); }
            ENDHLSL
        }
    }
}
