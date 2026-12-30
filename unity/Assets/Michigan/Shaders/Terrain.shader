// The ground (terrain.gdshader). Every cell of the tile's _Layers grid names a texture (GroundPaint.cs); they meet in a
// crisp, uneven line. Far away, and on tiles that are not near (_FAR), only the color is drawn.
Shader "Michigan/Terrain"
{
    Properties
    {
        [NoScaleOffset] _Layers ("Color from afar, texture number in alpha", 2D) = "gray" {}
        [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {}
        [NoScaleOffset] _Noise ("Noise", 2D) = "gray" {}
        _Rows ("Which way the fields lie", Vector) = (1, 0, 0, 0)
        [Toggle(_FAR)] _Far ("Only the color", Float) = 0
    }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry+10" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float4 _Layers_TexelSize;
            float4 _Rows;
            float _Far;
        CBUFFER_END
        ENDHLSL

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma shader_feature_local_fragment _FAR
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"

            TEXTURE2D(_Layers); SAMPLER(sampler_Layers);
            TEXTURE2D_ARRAY(_Ground); SAMPLER(sampler_Ground);
            TEXTURE2D(_Noise); SAMPLER(sampler_Noise);

            static const float FAR = 0.8;              // meters per pixel
            static const float SHARP = 0.5;            // sharper mipmaps than usual: seen flat, the ground would be a blur
            static const int DIRT = 21, ORCHARD = 41;  // GroundLayers.cs
            static const float3 BARE = float3(0.44, 0.35, 0.26);

            struct Vertex { float3 at : POSITION; float3 up : NORMAL; float2 uv : TEXCOORD0; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 up : TEXCOORD2;
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.uv = v.uv;
                o.up = v.up;                           // tiles are never turned
                return o;
            }

            // Its rows follow the fields.
            bool InRows(int k) { return (k >= 25 && k <= 30) || k == 33 || (k >= 35 && k <= 41); }

            float3 GroundAt(int k, float2 p, float2 dx, float2 dy)
            {
                float s = k == ORCHARD ? 1.0 / 8.0 : 1.0 / 4.0;
                // (Unity keeps pictures upside down, compared to Godot.)
                float2 turn = float2(s, -s);
                return SAMPLE_TEXTURE2D_ARRAY_GRAD(_Ground, sampler_Ground, p * turn, k, dx * turn * SHARP, dy * turn * SHARP).rgb;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 n = normalize(i.up);
                float3 c = SAMPLE_TEXTURE2D(_Layers, sampler_Layers, i.uv).rgb;
            #ifdef _FAR
                if (i.up.y < 0.76) c = BARE;
            #else
                float2 p = i.uv * 1000.0;              // meters in the tile, to the east and to the SOUTH
                float2 dx = ddx(p), dy = ddy(p);
                float2 side = float2(p.x + p.y, i.world.y);
                float2 sx = ddx(side), sy = ddy(side);
                if (max(dot(dx, dx), dot(dy, dy)) < FAR * FAR)
                {
                    // The period divides 1000 m, so the pattern goes on from tile to tile.
                    float m = SAMPLE_TEXTURE2D_GRAD(_Noise, sampler_Noise, p / 12.5, dx / 12.5, dy / 12.5).r;
                    int cells = (int)_Layers_TexelSize.z;
                    int2 cell = clamp((int2)floor(i.uv * cells + (m - 0.5) * float2(1.1, -1.1)), 0, cells - 1);
                    int code = (int)(LOAD_TEXTURE2D(_Layers, cell).a * 255.0 + 0.5);
                    if (i.up.y < 0.76)
                    {
                        // Too steep for plants: bare earth, seen from the side.
                        code = DIRT; p = side; dx = sx; dy = sy;
                    }
                    else
                    {
                        if (InRows(code & 63))
                        {
                            float2 e = float2(_Rows.x, -_Rows.y), s = float2(_Rows.y, _Rows.x);
                            p = float2(dot(e, p), dot(s, p)) + _Rows.zw;
                            dx = float2(dot(e, dx), dot(s, dx));
                            dy = float2(dot(e, dy), dot(s, dy));
                        }
                        if (code >= 64) { p = p.yx; dx = dx.yx; dy = dy.yx; }
                    }
                    c = GroundAt(code & 63, p, dx, dy) * (0.90 + 0.20 * m);
                }
            #endif
                float3 toEye = GetCameraPositionWS() - i.world;
                float away = length(toEye);
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = Sun(n, toEye / away, sun.direction, sun.color, shadow, 1) + Ambient(n);
                return float4(Finish(FromSRGB(c) * light + Sheen(n), away), 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Shadow"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;

            float4 Vert(float3 at : POSITION, float3 up : NORMAL) : SV_POSITION
            {
                float4 c = TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(at), up, _LightDirection));
                return ApplyShadowClamping(c);
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
