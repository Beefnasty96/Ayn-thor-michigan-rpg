// What grows round the player (plant.gdshader with WILD, ground_cover.gdshader; GroundCover.cs): all plants of a kind in 20 m of land are one
// draw from one buffer. No shadows, and they grow in one by one instead of popping up.
//   _PLAIN     stones, logs and pumpkins: without pictures
// For the plants: color.rgb = the colour of what is grey in the picture, .a = how much of the colour of the single plant it takes;
// uv2.x = picture + metres it moves in the wind, uv2.y = 2 * (choices + 16 * pictures from one choice to the next) + how light it is there.
Shader "Michigan/Wild"
{
    Properties { [NoScaleOffset] _Plants ("Plants", 2DArray) = "" {} _Plain ("Unused", Float) = 0 }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Cull Off
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma shader_feature_local _PLAIN
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "TreeLight.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Plain;
            CBUFFER_END
            TEXTURE2D_ARRAY(_Plants); SAMPLER(sampler_Plants);

            // Cover.Plant. place: from the north-west corner of the 20 m, z to the SOUTH; turn: cosine and sine times its size, how high.
            struct Plant { float3 place, turn; float4 tint; };
            StructuredBuffer<Plant> _Parts;
            int _First;                    // the first one of this draw
            float3 _Tile;                  // that corner in the scene
            float _FadeEnd;

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; uint number : SV_InstanceID; };

            struct Pixel
            {
                float4 clip : SV_POSITION;
                float3 tint : TEXCOORD0;
            #ifdef _PLAIN
                float3 world : TEXCOORD1;
                float3 normal : TEXCOORD2;
            #else
                float3 picture : TEXCOORD1;
                float3 light : TEXCOORD2;
                float2 look : TEXCOORD3;   // what is thinner than this is a gap; how light things with a colour of their own are
            #endif
            };

            // Its size at this distance, and a number of its own (0 to 1).
            float Grown(float3 root, out float own)
            {
                // (By its place in Godot's scene, whose z goes south.)
                float2 p = float2(root.x, -root.z);
                own = frac(sin(dot(floor(p * 8.0) / 8.0, float2(12.9898, 78.233))) * 437.5);
                return 1.0 - smoothstep(_FadeEnd * (0.45 + 0.45 * own), _FadeEnd * (0.6 + 0.4 * own), distance(root.xz, GetCameraPositionWS().xz));
            }

            Pixel Vert(Vertex v)
            {
                Pixel o;
                Plant k = _Parts[_First + v.number];
                float3 root = _Tile + k.place * float3(1, 1, -1), at = v.at; float own, size = Grown(root, own);
                if (size <= 0) { o = (Pixel)0; o.clip = float4(2, 2, 2, 1); return o; }
                at *= size;
                // (Godot's basis: x = (c, 0, -s), z = (s, 0, c), its z to the south.)
                #define TURN(p) (float3(k.turn.x * (p).x + k.turn.y * (p).z, k.turn.z * (p).y, k.turn.y * (p).x - k.turn.x * (p).z))
            #ifdef _PLAIN
                float3 world = root + TURN(at);
                o.world = world; o.normal = TURN(v.normal);
                o.tint = FromSRGB(v.color.rgb * k.tint.rgb);
            #else
                int code = (int)(v.uv2.y * 0.5); float shade = v.uv2.y - 2.0 * code, sway = frac(v.uv2.x);
                float layer = floor(v.uv2.x) + floor(min(k.tint.a, 0.999) * (code & 15)) * (code >> 4);
                o.tint = lerp(1.0, k.tint.rgb, v.color.a) * v.color.rgb;
                float3 view = root + TURN(at) - GetCameraPositionWS(), n = normalize(TURN(v.normal)); float far = length(view);
                o.light = TreeSun(n, shade, view / max(far, 0.01), _MainLightPosition.xyz) + TreeSky(n, shade);
                o.picture = float3(v.uv.x, 1.0 - v.uv.y, layer);
                // Coarser mipmaps are thinner: the limit goes down with them.
                o.look = float2(lerp(0.45, 0.22, saturate(far / 30.0)), 0.90 + 0.22 * own);
                float t = _Time.y * 1.7 + root.x * 0.16 - root.z * 0.21, gust = 0.55 + 0.45 * sin(t * 0.37);
                at.xz += float2(sin(t + own * 9.0) + 0.6, cos(t * 0.83 + own * 14.0)) * (sway * 0.30 * gust);
                float3 world = root + TURN(at);
            #endif
                o.clip = TransformWorldToHClip(world);
                return o;
            }

            float4 Frag(Pixel i, bool front : SV_IsFrontFace) : SV_Target
            {
            #ifdef _PLAIN
                // Lit like the ground it lies on, whichever way a face looks.
                float3 toEye = GetCameraPositionWS() - i.world, n = normalize(i.normal); float away = length(toEye); toEye /= away;
                n = normalize(lerp(dot(n, toEye) > 0 ? n : -n, float3(0, 1, 0), 0.75));
                Light sun = GetMainLight();
                return float4(Finish(i.tint * (Sun(n, toEye, sun.direction, sun.color, 1, 1) + Ambient(n)), away), 1);
            #else
                float4 c = SAMPLE_TEXTURE2D_ARRAY(_Plants, sampler_Plants, i.picture.xy, i.picture.z);
                clip(c.a - i.look.x);
                // (The picture is linear here.) Grey takes the colour of the plant.
                float3 p = LinearToSRGB(c.rgb); float top = max(p.r, max(p.g, p.b)), grey = 1.0 - smoothstep(0.13, 0.26, (top - min(p.r, min(p.g, p.b))) / max(top, 0.01));
                p = FromSRGB(saturate(p * lerp(i.look.y, i.tint * 1.70, grey)));
                return float4(saturate(Filmic(p * i.light)), 1);
            #endif
            }
            ENDHLSL
        }
    }
}
