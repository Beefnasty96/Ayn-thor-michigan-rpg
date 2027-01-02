// Zombies with their clothes, all in one: the skin's painted picture and small pictures of the clothes, lit softly. Draws both sides, for
// hair and open jackets. Every triangle is lit as the flat facet it is. (character.gdshader, stump.gdshader.)
// _OWN: the player's own clothes, which get dirty, bloody, wet and torn and can be mended (ClothesCare); _Studio: lit for the page with the clothes.
// _HURT: with the wounds of its body, and where limbs were cut off. _INHAND: the player's own arms, never in a wall (near.gdshaderinc).
//   at, uv (the skin's picture), uv2 (the piece's own), piece = (picture of the clothes: low byte; high byte, + 16: it hangs free of the
//   skin; how worn; a number of its own), bones and how much they count.
Shader "Michigan/Zombie"
{
    Properties
    {
        [NoScaleOffset] _Skins ("Skins", 2DArray) = "" {}
        [NoScaleOffset] _Clothes ("Clothes", 2DArray) = "" {}
        [NoScaleOffset] _Wear ("How clothes get old: red tears, green blood, blue dirt", 2D) = "black" {}
    }

    HLSLINCLUDE
    #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
    struct Row3 { float4 x, y, z; };
    StructuredBuffer<Row3> _Bones;                           // places in the scene, 37 for each body (ZombieBodies)
    int _First;
    float _Skin;
    struct Vertex { float3 at : POSITION; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 piece : TEXCOORD2; uint4 bones : TEXCOORD3; float4 much : TEXCOORD4; uint number : SV_InstanceID; };

    float3 Bend(Vertex v)
    {
        uint first = _First + v.number * 37; float4 p = float4(v.at, 1); float3 at = 0;
        [unroll] for (int k = 0; k < 4; k++)
        {
            if (k > 0 && v.much[k] <= 0) break;
            Row3 b = _Bones[first + v.bones[k]];
            at += v.much[k] * float3(dot(b.x, p), dot(b.y, p), dot(b.z, p));
        }
        return at;
    }
    ENDHLSL

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }
        Cull Off

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #pragma multi_compile _ _HURT
            #pragma multi_compile_vertex _ _INHAND
            #pragma shader_feature_local _ _OWN
            TEXTURE2D_ARRAY(_Skins); SAMPLER(sampler_Skins);
            TEXTURE2D_ARRAY(_Clothes); SAMPLER(sampler_Clothes);
            TEXTURE2D(_Wear); SAMPLER(sampler_Wear);

            #if defined(_HURT) || defined(_OWN)
            float RoughEdge(float2 p) { return sin(p.x * 310.0 + sin(p.y * 270.0) * 2.0) * sin(p.y * 350.0 + sin(p.x * 230.0) * 2.0); }
            #endif

            #ifdef _OWN
            float4 _Care[12];                                // dirt, blood and wet of the piece in each slot
            float4 _Rips[20], _RipWhat[20];                  // holes and patches: where on the skin's picture and picture per metre; which slot, 0 a hole or 1 and up the cloth of a patch, how big in metres, the picture of what is worn below (-1: skin)
            int _RipCount; float _Studio;
            static const float3 patchColor[4] = { float3(0.10, 0.045, 0.02), float3(0.035, 0.065, 0.14), float3(0.24, 0.045, 0.04), float3(0.42, 0.39, 0.32) };      // leather, denim, wool, cotton (Sewing.Cloths)

            void WearOut(float2 uv, float2 uv2, float4 cared, float3 old, float3 body, inout float3 cloth, inout float bare)
            {
                cloth *= 1.0 - 0.45 * cared.z;
                cloth = lerp(cloth, float3(0.105, 0.075, 0.045), smoothstep(1.0 - cared.x * 1.1, 1.6 - cared.x * 0.6, old.b) * 0.80 * min(cared.x * 3.0, 1.0));
                cloth = lerp(cloth, float3(0.070, 0.007, 0.006), smoothstep(1.00 - cared.y * 0.60, 1.16 - cared.y * 0.48, old.g) * 0.88);
                for (int k = 0; k < _RipCount; k++)
                {
                    float4 at = _Rips[k], what = _RipWhat[k]; if (abs(what.x - cared.w) > 0.5) continue;
                    float2 d = (uv - at.xy) / abs(at.z); float big = what.z; if (length(d) > big * 1.6) continue;
                    if (what.y < 0.5)
                    {
                        // Pale threads around it, and dark just inside.
                        float r = length(d * float2(1.25, 0.8)) * (1.0 + 0.22 * RoughEdge(d * 0.6)), hole = step(r, big);
                        cloth = lerp(cloth, cloth * 1.35 + 0.03, step(r, big * 1.18));
                        float3 below = what.w < -0.5 ? body : SAMPLE_TEXTURE2D_ARRAY_LOD(_Clothes, sampler_Clothes, float2(uv2.x, 1.0 - uv2.y), what.w, 0).rgb;
                        cloth = lerp(cloth, below * lerp(0.75, 0.25, smoothstep(0.72, 1.0, r / big)), hole);
                        bare = max(bare, hole * step(what.w, -0.5) * step(r, big * 0.8));
                    }
                    else
                    {
                        float turn = 0.30 * sin(at.x * 91.0 + what.x * 2.0), s = sin(turn), c = cos(turn); d = float2(c * d.x - s * d.y, s * d.x + c * d.y);
                        float2 q = abs(d) / big; float edge = max(q.x, q.y); float3 stuff = patchColor[clamp((int)(what.y - 0.5), 0, 3)] * (0.88 + 0.12 * sin(d.x * 1500.0) * sin(d.y * 1500.0));
                        // A seam of pale stitches just inside its edge.
                        float along = q.x > q.y ? d.y : d.x, seam = step(0.80, edge) * step(edge, 0.89) * step(0.0, sin(along * 620.0));
                        stuff = lerp(stuff, float3(0.62, 0.57, 0.46), seam); stuff = lerp(stuff, float3(0.105, 0.075, 0.045), 0.45 * cared.x);
                        cloth = lerp(cloth, stuff * lerp(1.0, 0.55, step(0.95, edge)), step(edge, 1.0));
                    }
                }
            }
            #endif

            #ifdef _HURT
            StructuredBuffer<float4> _Wounds;                // for each body: how many, and 12 times xy where on the skin's picture, z picture per metre, w size of the stain in metres; below 0 a gauze pad (a dirty one if z is, too)
            int _WoundFirst;

            // Where a limb was cut: bone in the middle, meat around it.
            float3 Stump(float2 uv)
            {
                float2 d = uv - 0.5; float a = atan2(d.y, d.x), r = length(d) * 2.0 * (1.0 + 0.07 * sin(a * 5.0) + 0.05 * sin(a * 11.0 + 2.0));
                float3 meat = lerp(float3(0.34, 0.025, 0.025), float3(0.16, 0.008, 0.010), smoothstep(-0.3, 0.6, sin(a * 7.0 + r * 9.0)));
                float3 bone = lerp(float3(0.30, 0.05, 0.04), float3(0.72, 0.66, 0.52), smoothstep(0.10, 0.20, r));
                return lerp(bone, meat, smoothstep(0.32, 0.38, r));
            }

            void Bleed(float2 uv, uint first, float skin, inout float3 c, inout float wet)
            {
                int many = (int)_Wounds[first].x;
                for (int k = 1; k <= many; k++)
                {
                    float4 w = _Wounds[first + k]; float2 d = (uv - w.xy) / abs(w.z);
                    if (w.w < 0.0)
                    {
                        float2 off = abs(d) / -w.w; float pad = step(max(off.x, off.y), 1.0), tape = step(off.x, 1.55) * step(0.62, off.y) * step(off.y, 0.90), weave = 0.90 + 0.10 * sin(d.x * 1900.0) * sin(d.y * 1900.0);
                        float old = step(w.z, 0.0) * (1.0 - smoothstep(0.25, 0.85, length(off) * (1.0 + 0.2 * RoughEdge(d))));
                        c = lerp(c, lerp(float3(0.80, 0.78, 0.72) * weave, float3(0.24, 0.05, 0.03), old * 0.85), pad * skin); c = lerp(c, float3(0.86, 0.80, 0.68), tape * skin * 0.85);
                        continue;
                    }
                    float r = length(d) * (1.0 + 0.28 * RoughEdge(d)), stain = 1.0 - smoothstep(w.w * 0.45, w.w, r);
                    c = lerp(c, float3(0.17, 0.012, 0.012), stain * 0.88); c = lerp(c, float3(0.018, 0.002, 0.002), 1.0 - smoothstep(0.005, 0.009, r)); wet = max(wet, stain);
                }
            }
            #endif

            struct Pixel
            {
                float4 clip : SV_POSITION;
                float4 uv : TEXCOORD0;
                float3 from : TEXCOORD1;                     // from the eye: far from 0 the facets of what is close would come out grainy
                nointerpolation float4 piece : TEXCOORD2;    // which picture (4095 is skin), does it hang free, how worn, a number of its own
                #ifdef _HURT
                nointerpolation uint wounds : TEXCOORD3;
                #endif
                #ifdef _OWN
                nointerpolation float4 cared : TEXCOORD4;    // dirt, blood, wet, and the slot or -1
                #endif
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                float3 world = Bend(v); o.clip = TransformWorldToHClip(world); o.from = world - GetCameraPositionWS();
                o.uv = float4(v.uv, v.uv2);
                float high = floor(v.piece.y * 255.0 + 0.5);
                #ifdef _OWN
                float own = step(31.5, high); high -= own * 32.0; int slot = (int)(v.piece.w * 255.0 / 16.0 + 0.5); o.cared = own > 0.5 ? float4(_Care[min(slot, 11)].xyz, slot) : float4(0, 0, 0, -1);
                #endif
                float loose = step(15.5, high);
                o.piece = float4(floor(v.piece.x * 255.0 + 0.5) + (high - loose * 16.0) * 256.0, loose, v.piece.zw);
                #ifdef _HURT
                o.wounds = _WoundFirst + v.number * 13;
                #endif
                #ifdef _INHAND
                o.clip.z = o.clip.w * 0.9 + o.clip.z * 0.02;
                #endif
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float worn = i.piece.z;
                // (Pictures begin at the top in Godot, at the bottom here.)
                float3 body = SAMPLE_TEXTURE2D_ARRAY(_Skins, sampler_Skins, float2(i.uv.x, 1.0 - i.uv.y), _Skin).rgb;
                float3 cloth = SAMPLE_TEXTURE2D_ARRAY(_Clothes, sampler_Clothes, float2(i.uv.z, 1.0 - i.uv.w), min(i.piece.x, 2047.0)).rgb;
                // Holes show the skin, so what hangs free only gets dirty.
                float2 w = (i.piece.y > 0.5 ? i.uv.zw : i.uv.xy * 3.0) + float2(i.piece.w, i.piece.w * 7.0);
                float3 old = SAMPLE_TEXTURE2D(_Wear, sampler_Wear, float2(w.x, 1.0 - w.y)).rgb;
                cloth = lerp(cloth, float3(0.115, 0.085, 0.055), smoothstep(1.0 - worn * 0.9, 1.6 - worn * 0.5, old.b) * 0.8);
                cloth = lerp(cloth, float3(0.075, 0.008, 0.007), smoothstep(1.02 - worn * 0.24, 1.08 - worn * 0.22, old.g) * 0.85);
                float bare = 0;
                #ifdef _OWN
                if (i.cared.w > -0.5) WearOut(i.uv.xy, i.uv.zw, i.cared, old, body, cloth, bare);
                #endif
                float torn = old.r - (1.01 - worn * 0.13);
                cloth *= 1.0 - 0.55 * smoothstep(-0.05, 0.0, torn) * (1.0 - i.piece.y);
                float skin = max(step(4094.5, i.piece.x), step(0.0, torn) * (1.0 - i.piece.y) * step(0.01, worn)); skin = max(skin, bare);
                float3 c = lerp(cloth, body, skin); float wet = 0;
                #ifdef _HURT
                Bleed(i.uv.xy, i.wounds, skin, c, wet);
                if (abs(i.piece.x - 4094.0) < 0.5) { c = Stump(i.uv.xy); wet = 1; }
                #endif

                float3 toEye = -i.from, world = GetCameraPositionWS() + i.from; float away = length(toEye);
                float3 n = normalize(cross(ddx(i.from), ddy(i.from)));
                n = dot(n, toEye) < 0.0 ? -n : n;
                Light sun = GetMainLight(TransformWorldToShadowCoord(world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(world));
                // Light that goes a little round the edges (diffuse_lambert_wrap, for a roughness of 0.9).
                float3 light = max(0.0, (dot(n, sun.direction) + 0.9) / (1.9 * 1.9)) * shadow * sun.color;
                float3 around = Ambient(n) + HandLight(world, n);
                #ifdef _OWN
                if (_Studio > 0.5) { float3 view = mul((float3x3)UNITY_MATRIX_V, n); light = max(0.0, dot(view, normalize(float3(-0.45, 0.65, 0.62)))) * 1.05; around = 0.42 + 0.16 * view.y; }
                #endif
                float3 lit = c * (light + around);
                #ifdef _HURT
                // Fresh blood shines a little.
                float gleam = saturate(dot(n, normalize(sun.direction + toEye / max(away, 0.01)))); lit += wet * 0.10 * pow(gleam, 24.0) * shadow * sun.color;
                #endif
                return float4(Finish(lit, away), 1);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Shadow"
            Tags { "LightMode" = "ShadowCaster" }
            ColorMask 0
            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            float4 Vert(Vertex v) : SV_POSITION { return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(Bend(v), _LightDirection, _LightDirection))); }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
