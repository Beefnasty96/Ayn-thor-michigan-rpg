// The outer side of door leaves (door.gdshader). color.rgb = paint (sRGB), color.a = (style + 8 if wood) / 16.
// uv = meters from the middle of a leaf of the usual size, uv2 = how large it really is (doors for cars), see BuildingMesh.Leaves.
Shader "Michigan/Door"
{
    Properties { [NoScaleOffset] _Surface ("Surface textures", 2DArray) = "" {} }
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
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
            #include "SurfaceTex.hlsl"
            #include "Facade.hlsl"

            static const int PANELS = 0;       // six panels
            static const int HALF_GLASS = 1;   // window above, two panels below
            static const int GLASS_DOOR = 2;        // shop door in a metal frame
            static const int FLUSH = 3;        // plain steel with a small window
            static const int FAN = 4;          // small lights at the top, long panels
            static const int PLANKS = 5;
            static const int ROLL = 6;         // doors for cars: slats ...
            static const int SECTIONS = 7;     // ... or panels, one row of them glass

            struct Vertex { float3 at : POSITION; float4 color : COLOR; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 more : TEXCOORD2; };      // more: 1 if it is baked into the tile, 0, building
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                nointerpolation float3 paint : TEXCOORD2;
                nointerpolation int2 kind : TEXCOORD3;         // style, wood
                nointerpolation float4 size : TEXCOORD4;       // of the texture, of the leaf
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                // The leaves of buildings with an inside are drawn there.
                if (v.more.x > 0.5) { int slot = SlotOf(v.more.z); if (slot >= 0 && _OpenIds[slot].y > 0.5) o.clip = float4(2, 2, 2, 1); }
                o.uv = v.uv; o.paint = v.color.rgb;
                int k = (int)(v.color.a * 16.0 + 0.5);
                o.kind = int2(k & 7, k >> 3);
                o.size = float4(SURFACE[(k >> 3) == 1 ? S_F_WOOD : S_F_PAINTED].xy, v.uv2);
                return o;
            }

            // Signed distance to a rectangle, negative inside.
            float Rect(float2 p, float2 a, float2 b) { float2 d = max(a - p, p - b); return max(d.x, d.y); }

            float4 Frag(Pixel i) : SV_Target
            {
                int style = i.kind.x; bool wood = i.kind.y == 1, bay = style >= ROLL;
                float2 p = i.uv, leaf = i.size.zw;             // from the middle of the leaf
                if (bay) p = float2(p.x * leaf.x / 0.96, (p.y / 2.13 + 0.5) * leaf.y);   // up from the lower edge
                float2 uv = wood && !bay ? p.yx : p;           // grain runs up
                float3 c = SurfaceAt(wood && !bay ? S_F_WOOD : S_F_PAINTED, i.size.xy, i.paint, uv, ddx(uv), ddy(uv));
                float x = abs(p.x), pane = 1.0, panel = 1.0;   // distance to the glass, to a sunk panel
                float2 q = float2(x, p.y);
                float slatFar = smoothstep(0.02, 0.10, fwidth(p.y));
                if (style == PANELS)
                    panel = min(Rect(q, float2(0.06, 0.62), float2(0.36, 0.88)), min(Rect(q, float2(0.06, -0.10), float2(0.36, 0.50)), Rect(q, float2(0.06, -0.88), float2(0.36, -0.24))));
                else if (style == HALF_GLASS)
                {
                    pane = Rect(p, float2(-0.34, 0.0), float2(0.34, 0.86));
                    panel = Rect(q, float2(0.06, -0.86), float2(0.36, -0.16));
                }
                else if (style == GLASS_DOOR) pane = Rect(p, float2(-0.40, -0.78), float2(0.40, 0.94));
                else if (style == FLUSH) pane = Rect(p, float2(0.12, 0.25), float2(0.28, 0.75));
                else if (style == FAN)
                {
                    pane = max(Rect(float2(abs(x - 0.13 * floor(x / 0.13 + 0.5)), p.y), float2(-0.05, 0.64), float2(0.05, 0.86)), x - 0.34);
                    panel = Rect(q, float2(0.06, -0.88), float2(0.36, 0.48));
                }
                else if (style == ROLL)
                {
                    float slat = frac(p.y / 0.09);
                    c *= lerp(0.62 + 0.46 * smoothstep(0.0, 0.25, slat) * (1.0 - 0.35 * smoothstep(0.5, 1.0, slat)), 0.93, slatFar);
                    c = lerp(c, 0.10, step(p.y, 0.06));
                }
                else if (style == SECTIONS)
                {
                    float row = floor(p.y / 0.52), up = p.y - row * 0.52, n = max(floor(leaf.x / 0.62 + 0.5), 1.0), bw = leaf.x / n;
                    float at = abs(frac(p.x / bw + 0.5 * n) - 0.5) * bw;                // from the middle of a panel
                    float inset = max(at - (bw * 0.5 - 0.07), abs(up - 0.26) - 0.18);
                    if (row == 2.0) pane = inset; else panel = inset;
                    c *= 1.0 - 0.45 * step(up, 0.012);
                    c = lerp(c, 0.10, step(p.y, 0.05));
                }
                else
                {
                    c *= 1.0 - 0.45 * step(abs(frac(p.x / 0.16) - 0.5), 0.04);
                    c *= 1.0 - 0.18 * step(abs(abs(p.y) - 0.72), 0.07);
                }
                float3 toEye = GetCameraPositionWS() - i.world, n = normalize(cross(ddx(i.world), ddy(i.world)) + float3(0, 1e-9, 0));
                if (dot(n, toEye) < 0) n = -n;
                float away = length(toEye), rough = 0.55;
                toEye /= away;
                float3 glow = 0;
                // Sunk panels: lit bottom edge, dark top edge.
                float edge = smoothstep(0.03, 0.0, abs(panel));
                c *= 1.0 + edge * 0.35 * sign(-(frac(p.y * 0.5 + 0.5) - 0.5)) - 0.10 * step(panel, 0.0);
                if (pane < 0.0)
                {
                    float3 r = reflect(-toEye, n);
                    float3 sky = lerp(float3(0.30, 0.33, 0.29), float3(0.62, 0.73, 0.84), smoothstep(-0.04, 0.10, r.y));
                    float side = 1.0 - abs(dot(toEye, n));
                    glow = lerp(float3(0.03, 0.035, 0.04), FromSRGB(sky), 0.12 + 0.7 * side * side * side * side);
                    c = 0; rough = 0.12;
                }
                else if (pane < 0.025) c = style == GLASS_DOOR ? c * 0.7 : lerp(c, 0.85, 0.35);
                // Handle.
                float knob = style == GLASS_DOOR ? Rect(p, float2(0.33, -0.30), float2(0.37, 0.22)) : length(p - float2(0.40, -0.06)) - 0.032;
                if (knob < 0.0 && !bay) { c = float3(0.72, 0.66, 0.50); glow = 0; rough = 0.3; }
                c = pow(saturate(c), 2.2) * 0.85;
                Light sun = GetMainLight(TransformWorldToShadowCoord(i.world));
                float shadow = lerp(sun.shadowAttenuation, 1, GetMainLightShadowFade(i.world));
                float3 light = c * (Sun(n, toEye, sun.direction, sun.color, shadow, rough) + Ambient(n) + HandLight(i.world, n));
                light += Gleam(n, toEye, sun.direction, sun.color, shadow, rough, 0.3) + SkyOn(n, toEye, rough, 0.3) + glow;
                return float4(Finish(light, away), 1);
            }
            ENDHLSL
        }
    }
}
