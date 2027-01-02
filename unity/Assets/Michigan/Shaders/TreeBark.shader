// Trunks and limbs of trees near the player (tree_bark.gdshader). COLOR = the tint of the bark / 2.
Shader "Michigan/TreeBark"
{
    Properties { [NoScaleOffset] _Bark ("Bark", 2DArray) = "" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Off                             // (in Godot one sees the far side of the inside: see README)
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "TreeLight.hlsl"
            TEXTURE2D_ARRAY(_Bark); SAMPLER(sampler_Bark);

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float picture : TEXCOORD1; };
            struct Pixel { float4 clip : SV_POSITION; float3 pic : TEXCOORD0; centroid float3 world : TEXCOORD1; float3 normal : TEXCOORD2; nointerpolation float3 tint : TEXCOORD3; };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at); o.clip = Gone(TransformWorldToHClip(o.world), InHouse(o.world));
                o.normal = mul((float3x3)UNITY_MATRIX_M, v.normal);
                o.pic = float3(v.uv.x, -v.uv.y, v.picture); o.tint = v.color.rgb * 2.0;
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                OutOfHouse(InHouse(i.world));
                float3 c = SAMPLE_TEXTURE2D_ARRAY(_Bark, sampler_Bark, i.pic.xy, i.pic.z).rgb * i.tint;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                // The second part is what comes from the sky and from the leaves around, instead of looking up the open sky.
                float3 light = sun.color * (max(dot(normalize(i.normal), sun.direction), 0) * shadow) + float3(0.27, 0.27, 0.23);
                return float4(saturate(Filmic(c * light)), 1);
            }
            ENDHLSL
        }
    }
}
