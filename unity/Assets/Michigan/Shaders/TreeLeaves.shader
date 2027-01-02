// Branch tips of trees near the player (tree_leaves.gdshader). Which picture comes with the corner; how much of its own green a
// tree has is the number its renderer carries.
// COLOR.r = how light it is there, .g = how far it moves in the wind, .b = when.
Shader "Michigan/TreeLeaves"
{
    Properties { [NoScaleOffset] _Leaves ("Leaves", 2DArray) = "" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }
        Cull Off

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            #include "Look.hlsl"
            #include "TreeLight.hlsl"
            TEXTURE2D_ARRAY(_Leaves); SAMPLER(sampler_Leaves);

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float picture : TEXCOORD1; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float3 pic : TEXCOORD0;
                float3 light : TEXCOORD1;
                float3 cut : TEXCOORD2;          // what is thinner than this is a gap, how much of the tree has turned into a picture, how far in front of the eyes
                centroid float3 house : TEXCOORD3;
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                float3 eye = GetCameraPositionWS(), root = UNITY_MATRIX_M._m03_m13_m23, world = TransformObjectToWorld(v.at), view = world - eye;
                float d = length(view), own = unity_RendererUserValue / 65535.0;
                float3 n = normalize(mul((float3x3)UNITY_MATRIX_M, v.normal));
                o.light = TreeLight(n, v.color.r, view / d, _MainLightPosition.xyz) * TreeTint(own);
                o.pic = float3(v.uv.x, 1.0 - v.uv.y, v.picture);
                // Coarser mipmaps are thinner: the limit goes down with them.
                o.cut.xy = float2(lerp(0.50, 0.26, saturate(d / 40.0)), smoothstep(_TreeNear - FADE, _TreeNear, distance(root, eye)));
                float t = _Time.y * 1.7 + root.x * 0.13 + root.z * 0.09, gust = 0.55 + 0.45 * sin(t * 0.31);
                float3 sway = float3(sin(t + v.color.b * 9.0), 0.5 * sin(t * 1.9 + v.color.b * 21.0), cos(t * 0.83 + v.color.b * 14.0)) * (v.color.g * 0.09 * gust);
                o.clip = TransformObjectToHClip(v.at + sway);
                o.cut.z = o.clip.w; o.house = InHouse(world); o.clip = Gone(o.clip, o.house);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                OutOfHouse(i.house);
                // Whoever pushes through a tree sees past the leaves right in front of the eyes.
                float grain = TreeGrain(i.clip.xy);
                if (grain >= smoothstep(0.3, 1.3, i.cut.z)) discard;
                float4 c = SAMPLE_TEXTURE2D_ARRAY(_Leaves, sampler_Leaves, i.pic.xy, i.pic.z);
                if (c.a < i.cut.x || i.cut.y > 0.0 && grain < i.cut.y) discard;
                return float4(saturate(Filmic(c.rgb * i.light)), 1);
            }
            ENDHLSL
        }
    }
}
