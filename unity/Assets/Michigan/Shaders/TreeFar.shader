// Trees farther away than _TreeNear: a picture of the model on a strip that turns to the camera (tree_far.gdshader). In the shadow map it
// turns to the sun instead, and stands there for the near trees too. No mesh: the corners come from their number, the trees from
// a buffer for each tile (Woods.Picture) and what they are like from one for all models (TreeDrawer.cs).
Shader "Michigan/TreeFar"
{
    Properties { [NoScaleOffset] _Pictures ("Pictures", 2DArray) = "" {} }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    #include "Look.hlsl"
    #include "TreeLight.hlsl"

    static const float SMALL_VIEW = 110.0;

    struct Tree { float3 at; uint packed; };
    struct Model { float width, low, top; uint strip; };     // half the width; the strip's at four heights, 8 bits each: 0 to 15
    StructuredBuffer<Tree> _Trees;
    StructuredBuffer<Model> _Models;
    CBUFFER_START(UnityPerMaterial)
        float _Unused;
    CBUFFER_END
    int _First;                                              // the first tree of this piece
    float3 _Tile;                                            // where the tile stands in the scene
    TEXTURE2D_ARRAY(_Pictures); SAMPLER(sampler_Pictures);

    struct Pixel
    {
        float4 clip : SV_POSITION;
        float3 pic : TEXCOORD0;
        #ifndef SHADOW
        float3 light : TEXCOORD1;
        nointerpolation float2 cut : TEXCOORD2;
        #endif
    };

    // toSun: only for the shadow map.
    Pixel Corner(uint corner, uint number, float3 toSun)
    {
        Tree t = _Trees[_First + number];
        uint k = t.packed & 2047, flags = t.packed >> 19 & 3;
        Model m = _Models[k];
        float size = (t.packed >> 21) / 1400.0, width = m.width * size, low = m.low * size, tall = m.top * size - low, own = (t.packed >> 11 & 255) / 256.0;
        float3 root = _Tile + t.at + float3(0, low, 0);
        uint row = corner >> 1;
        float side = (corner & 1) == 1 ? 1.0 : -1.0, wide = float(m.strip >> (row * 8) & 255) / 15.0, up = row / 3.0, d = 0.0;
        bool below = flags >= 2, hidden;
        float3 toEye;
        #ifdef SHADOW
            toEye = toSun;
            // A little behind the tree, or the tree would stand in its own shadow.
            root -= toEye * (0.5 + 0.35 * width);
            hidden = flags != 0;
        #else
            float3 eye = GetCameraPositionWS();
            toEye = eye - (root + float3(0, tall * 0.5, 0));
            d = distance(root, eye);
            toEye /= max(length(toEye), 0.01);
            hidden = d < _TreeNear - FADE || below && d > SMALL_VIEW;
        #endif
        if (below) tall *= 1.0 - smoothstep(SMALL_VIEW * 0.7, SMALL_VIEW, d);
        float3 right = normalize(float3(-toEye.z, 0, toEye.x) + float3(1e-5, 0, 0)), rise = float3(0, 1, 0);
        #ifndef SHADOW
            // Seen from high above, the strip leans back.
            rise = normalize(lerp(rise, cross(right, toEye), 0.55 * smoothstep(0.35, 0.9, abs(toEye.y))));
        #endif
        float3 world = hidden ? root : root + right * (side * wide * width) + rise * (up * tall);
        Pixel o;
        o.clip = TransformWorldToHClip(world);
        o.pic = float3((float2(k % 16, 9 - k / 16 % 10) + float2(0.5 + 0.5 * side * wide, up)) * float2(1.0 / 16.0, 1.0 / 10.0), k / 160);
        #ifndef SHADOW
            // Lit like a ball: the middle of the crown faces the camera, its edges look sideways.
            float3 facing = normalize(float3(toEye.x, 0, toEye.z) + float3(1e-5, 0, 0));
            float3 n = normalize(right * (side * 0.85) + facing * 0.55 + float3(0, (up - 0.45) * 1.1 + 0.20, 0));
            // Below the crowns it is darker.
            o.light = TreeLight(n, row == 0 ? 0.60 : row == 1 ? 0.90 : 1.0, -toEye, _MainLightPosition.xyz) * TreeTint(own);
            o.cut = float2(lerp(0.45, 0.30, saturate(d / 300.0)), smoothstep(_TreeNear - FADE, _TreeNear, d));
        #endif
        return o;
    }
    ENDHLSL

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
            #define SHADOW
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
