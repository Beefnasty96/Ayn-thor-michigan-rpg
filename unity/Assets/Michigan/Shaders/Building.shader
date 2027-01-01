// Buildings from outside (building.gdshader). color.rgb = tint (sRGB), color.a = material (Surfaces.cs, chosen by BuildingFinish.cs).
// uv = meters; plain parts under the eaves have uv = -1. Windows: see Facade.hlsl.
// Glass mirrors. With _OPEN, for the walls around the player, that of buildings whose inside is there is a hole (Insides.cs puts Glass.shader into it):
// a shader that can leave holes keeps the chip from skipping what is hidden, so all others get the one that can't.
Shader "Michigan/Building"
{
    Properties { [NoScaleOffset] _Surface ("Surface textures", 2DArray) = "" {} }
    SubShader
    {
        // First of all: they hide much of the ground.
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        HLSLINCLUDE
        #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
        CBUFFER_START(UnityPerMaterial)
            float _Unused;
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
            #pragma shader_feature_local _ _OPEN
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"
            #include "SurfaceTex.hlsl"
            #include "Facade.hlsl"

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 more : TEXCOORD2; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                nointerpolation float3 normal : TEXCOORD2;
                nointerpolation float4 tint : TEXCOORD3;       // a: which of 977 looks this building has
                nointerpolation int4 kind : TEXCOORD4;         // windows (more.y), material, material of the foundation, slot in _OpenIds
                nointerpolation float3 house : TEXCOORD5;      // storey, top, siding below the ground floor
                nointerpolation float3 surface : TEXCOORD6;
                nointerpolation float3 under : TEXCOORD7;
                nointerpolation float3 uv2 : TEXCOORD8;       // z: floors one can look into
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.normal = v.normal;
                o.uv = v.uv; o.uv2 = float3(v.uv2, 0.0); int slot = -1;
            #ifdef _OPEN
                slot = SlotOf(v.more.z);
                if (slot >= 0) o.uv2.z = _OpenIds[slot].y;
            #endif
                float own = v.more.z - 977.0 * floor(v.more.z / 977.0), r = Hash3(own, 6.0, 1.0);
                int layer = LayerOf(v.color.a), under = r < 0.45 ? S_CMU : (r < 0.80 ? S_CONCRETE_OLD : S_FIELDSTONE);
                o.tint = float4(v.color.rgb, own);
                o.kind = int4((int)(v.more.y + 0.5), layer, under, slot);
                float steps = floor(v.more.w / 1024.0);
                o.house = float3(max(v.more.x, 0.5), steps * 0.05, (v.more.w - steps * 1024.0) * 0.05);
                o.surface = SURFACE[layer]; o.under = SURFACE[under];
                return o;
            }

            // Painted woodwork and shutters.
            float3 Paint(float r)
            {
                if (r < 0.14) return float3(0.13, 0.19, 0.17);
                if (r < 0.28) return float3(0.18, 0.20, 0.29);
                if (r < 0.44) return float3(0.12, 0.12, 0.13);
                if (r < 0.56) return float3(0.38, 0.13, 0.12);
                if (r < 0.68) return float3(0.33, 0.25, 0.20);
                if (r < 0.80) return float3(0.36, 0.42, 0.38);
                if (r < 0.90) return float3(0.34, 0.42, 0.52);
                return float3(0.84, 0.83, 0.79);
            }

            float4 Frag(Pixel i) : SV_Target
            {
                float2 uv = i.uv, dx = ddx(uv), dy = ddy(uv);
                float storey = i.house.x, top = i.house.y, up = uv.y + i.house.z, own = i.tint.a;
                int packed = i.kind.x, layer = i.kind.y, drawn = layer;
                bool wall = !Between(layer, ROOF_FIRST, ROOF_LAST) && layer != 0;   // 0: under the eaves
                float3 material = i.surface, tint = i.tint.rgb;
                if (wall && up < -0.02) { drawn = i.kind.z; material = i.under; tint = float3(0.52, 0.51, 0.49); }
                float3 c = SurfaceAt(drawn, material.xy, tint, uv + float2(floor(Hash3(own, 3.0, 1.0) * 9.0) * 0.61, 0.0), dx, dy);
                float rough = material.z, spec = rough < 0.6 ? 0.4 : 0.15;
                float3 glow = 0, n = i.normal, toEye = GetCameraPositionWS() - i.world;
                float away = length(toEye);
                toEye /= away;
                if (wall)
                {
                    // Fade fine patterns out with distance so they don't shimmer.
                    float detail = 1.0 - smoothstep(0.02, 0.06, abs(dx.x) + abs(dx.y) + abs(dy.x) + abs(dy.y));
                    float seg = i.uv2.y < 0.0 ? -i.uv2.y : (float)(packed >> 16) * i.uv2.y + 1.0, corner = min(uv.x, seg - uv.x);
                    bool siding = Between(layer, SIDING_FIRST, SIDING_LAST) && layer != S_LOGS && layer != S_BARN_BOARD && layer != S_HEWN_LOGS && layer != S_WOOD_SLATS && layer != S_CEDAR_BOARDS
                        || layer == S_SIDING_BROKEN || layer == S_VINYL_SHAKE;
                    bool masonry = Between(layer, MASONRY_FIRST, MASONRY_LAST) || layer == S_BRICK_PATCHED || layer == S_BRICK_SOLDIER || layer == S_STONE_VENEER || layer == S_BRICK_LONG;
                    float r = Hash3(own, 4.0, 1.0);
                    float3 white = r < 0.62 ? float3(0.90, 0.90, 0.87) : (r < 0.80 ? float3(0.84, 0.79, 0.68) : (r < 0.92 ? float3(0.24, 0.21, 0.19) : i.tint.rgb * 0.75));
                    float3 stone = r < 0.5 ? float3(0.70, 0.67, 0.61) : (r < 0.8 ? float3(0.60, 0.57, 0.52) : i.tint.rgb * 0.8);
                    float3 trim = siding ? white : (masonry ? stone : i.tint.rgb * 0.82);
                    // Corner boards, eaves board or cornice.
                    float board = siding && up > -0.02 ? step(corner, 0.11) : 0.0;
                    board = max(board, step(top - uv.y, siding ? 0.2 : 0.3));
                    c = lerp(c, trim, board);
                    if (masonry) c *= 1.0 - 0.25 * step(abs(top - uv.y - 0.34), 0.04);

                    Win w = FindWindow(uv, i.uv2.xy, storey, packed, top);
                    if (w.style != W_NONE)
                    {
                        float hw = w.size.x * 0.5;
                        if (w.style == W_SHOP || w.style == W_FRONT)
                        {
                            // Panelled base, and a dark band over the glass for the name. On a wall with windows in it, only at the window (and
                            // no band at the chains, which have no style for windows upstairs: they bring their own).
                            bool at = w.style == W_SHOP || abs(w.p.x) < hw + 0.10;
                            if (at && w.p.y < w.size.y) c = trim * 0.55;
                            float over = w.p.y - w.size.z;
                            at = w.style == W_SHOP ? over < 0.75 : abs(w.p.x) < hw + 0.22 && over < 0.42 && ((packed >> 5) & 31) != 0;
                            if (at && over > 0.0) c = Paint(Hash3(own, 2.0, 1.0) * 0.89);
                        }
                        else if (w.style == W_SHUTTERS && w.p.y > w.size.y && w.p.y < w.size.z && abs(w.p.x) > hw + 0.09 && abs(w.p.x) < hw + 0.50)
                            c = Paint(Hash3(own, 5.0, 1.0)) * (1.0 - 0.3 * detail * step(0.6, frac(w.p.y / 0.07)));
                        // Surround: boards on siding, stone sill and lintel on brick.
                        bool framed = siding || w.style == W_ARCHED || w.style == W_BARRED;
                        if (framed && w.d > 0.0 && w.d < 0.10) c = trim;
                        if (w.style != W_CURTAIN && w.style != W_SHOP && w.style != W_FRONT && w.style != W_GLASSHOUSE && w.size.y > 0.1)
                        {
                            if (abs(w.p.x) < hw + 0.12 && w.p.y < w.size.y && w.p.y > w.size.y - 0.12) c = trim;
                            if (masonry && w.style != W_ARCHED && w.style != W_BARRED && abs(w.p.x) < hw + 0.15 && w.p.y > w.size.z && w.p.y < w.size.z + 0.2) c = trim;
                        }
                        if (w.d < 0.0)
                        {
                        #ifdef _OPEN
                            int part = PartAt(w, WindowState(w, i.kind.w));
                        #else
                            int part = PartAt(w, WIN_SHUT);
                        #endif
                            if (w.style == W_DECK) c = float3(0.10, 0.10, 0.11) * (0.6 + 0.6 * step(0.7, w.p.y));
                            else if (!IsGlass(w.style)) c = BigDoor(w, own);
                            else if (part == PART_FRAME)
                                c = (w.style == W_CURTAIN || w.style == W_SHOP || w.style == W_FRONT || w.style == W_OFFICE) ? float3(0.20, 0.21, 0.23) : (r < 0.80 ? float3(0.88, 0.88, 0.86) : float3(0.22, 0.19, 0.17));
                            else
                            {
                                bool cloth = Curtain(w, own) > 0.5;
                            #ifdef _OPEN
                                if (!cloth && (float)w.level < i.uv2.z - 0.5) discard;
                            #endif
                                glow = ClosedGlass(w, max(dot(toEye, n), 0.05), own, cloth, part == PART_HOLE);
                                c = 0; rough = 0.12; spec = 0;                    // the sky is in it already
                            }
                        }
                    }
                }
                // The palette is written in sRGB; real paint and brick are duller than it is.
                c = lerp(dot(c, float3(0.3, 0.59, 0.11)).xxx, c, 0.82);
                c = pow(saturate(c), 2.2) * 0.8;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = c * (Sun(n, toEye, sun.direction, sun.color, shadow, rough) + Ambient(n));
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, rough, spec) + SkyOn(n, toEye, rough, spec) + glow;
                return float4(Finish(light, away), 1);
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
            #pragma shader_feature_local _ _OPEN
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Shadows.hlsl"
            float3 _LightDirection;
            // Walls give way straight from the sun, not along their normals: one that is moved into the house leaves a slit at its end, and the sun a line of light
            // in the corner of a room. (As far as it takes for the same depth, so that walls still don't shade themselves.)
            float4 Clip(float3 at, float3 normal)
            {
                float3 p = TransformObjectToWorld(at), by = ApplyShadowBias(p, normal, _LightDirection) - p;
                return ApplyShadowClamping(TransformWorldToHClip(p - _LightDirection * (length(by) / max(dot(normal, _LightDirection), 0.15))));
            }
        #ifdef _OPEN
            // The sun shines into the rooms one can look into.
            #include "Look.hlsl"
            #include "Facade.hlsl"
            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 more : TEXCOORD2; };
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; nointerpolation float4 house : TEXCOORD1; nointerpolation float2 uv2 : TEXCOORD2; nointerpolation int2 packed : TEXCOORD3; };
            Pixel Vert(Vertex v)
            {
                Pixel o; int slot = SlotOf(v.more.z);
                o.clip = Clip(v.at, v.normal); o.uv = v.uv; o.uv2 = v.uv2; o.packed = int2((int)(v.more.y + 0.5), slot);
                o.house = float4(max(v.more.x, 0.5), floor(v.more.w / 1024.0) * 0.05, v.more.z - 977.0 * floor(v.more.z / 977.0), slot < 0 ? 0.0 : _OpenIds[slot].y);
                return o;
            }
            float4 Frag(Pixel i) : SV_Target
            {
                if (i.house.w > 0.5)
                {
                    Win w = FindWindow(i.uv, i.uv2, i.house.x, i.packed.x, i.house.y);
                    if (IsGlass(w.style) && w.d < 0.0 && (float)w.level < i.house.w - 0.5 && PartAt(w, WindowState(w, i.packed.y)) != PART_FRAME && Curtain(w, i.house.z) < 0.5) discard;
                }
                return 0;
            }
        #else
            float4 Vert(float3 at : POSITION, float3 normal : NORMAL) : SV_POSITION { return Clip(at, normal); }
            float4 Frag() : SV_Target { return 0; }
        #endif
            ENDHLSL
        }
    }
}
