// Trees farther away than _TreeNear: a picture of the model on a strip that turns to the camera (tree_far.gdshader). In the shadow map it
// turns to the sun instead, and stands there for the near trees too. No mesh: the corners come from their number, the trees from
// a buffer for each tile (Woods.Picture) and what they are like from one for all models (TreeDrawer.cs).
Shader "Michigan/TreeFar"
{
    Properties { [NoScaleOffset] _Pictures ("Pictures", 2DArray) = "" {} }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }
        Cull Off

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "TreeFar.hlsl"
            Pixel Vert(uint corner : SV_VertexID, uint number : SV_InstanceID) { return Corner(corner, number, 0); }
            float4 Frag(Pixel i) : SV_Target
            {
                float4 c = SAMPLE_TEXTURE2D_ARRAY(_Pictures, sampler_Pictures, i.pic.xy, i.pic.z);
                if (c.a < i.cut.x || i.cut.y < 1.0 && TreeGrain(i.clip.xy) >= i.cut.y) discard;
                return float4(saturate(Filmic(c.rgb * i.light)), 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #define SHADOW                       // before the corners are read: they are others then
            #include "TreeFar.hlsl"
            float3 _LightDirection;
            Pixel Vert(uint corner : SV_VertexID, uint number : SV_InstanceID)
            {
                Pixel o = Corner(corner, number, _LightDirection);
                #if UNITY_REVERSED_Z
                    o.clip.z = min(o.clip.z, UNITY_NEAR_CLIP_VALUE);
                #else
                    o.clip.z = max(o.clip.z, UNITY_NEAR_CLIP_VALUE);
                #endif
                return o;
            }
            float4 Frag(Pixel i) : SV_Target
            {
                clip(SAMPLE_TEXTURE2D_ARRAY(_Pictures, sampler_Pictures, i.pic.xy, i.pic.z).a - 0.4);
                return 0;
            }
            ENDHLSL
        }
    }
}
