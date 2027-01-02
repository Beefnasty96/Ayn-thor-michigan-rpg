// Names over the doors of shops, as Godot's Label3D draws them: letters with an outline, without light on them, seen from the front only
// and up to 120 m away. color = sRGB, uv2 = where a corner is from the middle of its name, metres to the right and up (ShopNames.cs).
Shader "Michigan/ShopName"
{
    Properties { [NoScaleOffset] _Letters ("Letters", 2D) = "black" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Off
            ZWrite Off
            Blend SrcAlpha OneMinusSrcAlpha
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Look.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            TEXTURE2D(_Letters); SAMPLER(sampler_Letters);
            static const float VIEW = 120.0;

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; nointerpolation float3 color : TEXCOORD1; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                float3 world = TransformObjectToWorld(v.at), right = normalize(float3(-v.normal.z, 0, v.normal.x));
                float3 toEye = GetCameraPositionWS() - (world - right * v.uv2.x - float3(0, v.uv2.y, 0));   // from the middle of the name
                float away = length(toEye);
                o.clip = away < VIEW && dot(toEye, v.normal) > 0 ? TransformWorldToHClip(world) : float4(2, 2, 2, 1);
                o.uv = float2(v.uv.x, 1.0 - v.uv.y);
                o.color = Finish(FromSRGB(v.color.rgb), away);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target { return float4(i.color, SAMPLE_TEXTURE2D(_Letters, sampler_Letters, i.uv).r); }
            ENDHLSL
        }
    }
}
