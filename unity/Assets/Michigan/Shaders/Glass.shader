// The panes of buildings you can look into (window_glass.gdshader): a faint tint, and the sky mirrored at glancing angles. From afar they look
// just like those of buildings without an inside, and clear up as you come closer.
Shader "Michigan/Glass"
{
    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Transparent" "Queue" = "Transparent" }

        Pass
        {
            Name "Forward"
            Tags { "LightMode" = "UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            HLSLPROGRAM
            #pragma target 3.5
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
            CBUFFER_END
            #include "Look.hlsl"
            #include "Facade.hlsl"

            static const float CLEAR = 7.0;     // meters: from here on you see all there is to see in the rooms,
            static const float CLOSED = 27.0;   // and from here nothing

            struct Vertex { float3 at : POSITION; float3 normal : NORMAL; float2 uv : TEXCOORD0; float2 uv2 : TEXCOORD1; float4 more : TEXCOORD2; };
            struct Pixel
            {
                float4 clip : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                nointerpolation float3 normal : TEXCOORD2;
                nointerpolation float4 house : TEXCOORD3;      // storey, top, which of 977 looks, seen
                nointerpolation int2 kind : TEXCOORD4;         // windows (more.y), slot
                nointerpolation float2 uv2 : TEXCOORD5;
            };

            Pixel Vert(Vertex v)
            {
                Pixel o;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.normal = v.normal; o.uv = v.uv; o.uv2 = v.uv2;
                int slot = SlotOf(v.more.z);
                o.house = float4(max(v.more.x, 0.5), floor(v.more.w / 1024.0) * 0.05, v.more.z - 977.0 * floor(v.more.z / 977.0), slot < 0 ? 0.0 : _OpenIds[slot].z);
                o.kind = int2((int)(v.more.y + 0.5), slot);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target
            {
                Win w = FindWindow(i.uv, i.uv2, i.house.x, i.kind.x, i.house.y);
                if (!IsGlass(w.style)) discard;
                int state = WindowState(w, i.kind.y);
                // Only where the walls leave a hole for it. They draw the frame, the bars and the curtains in this same plane: glass over them flickers.
                if (w.d >= 0.0 || PartAt(w, state) != PART_GLASS || Curtain(w, i.house.z) > 0.5) discard;
                float3 v = i.world - GetCameraPositionWS(), n = i.normal;
                float away = length(v);
                v /= away;
                float3 r = reflect(v, n), sky = lerp(float3(0.70, 0.78, 0.86), float3(0.32, 0.52, 0.80), saturate(r.y * 1.6));
                float side = 1.0 - abs(dot(v, n)), fresnel = side * side * side * side;
                bool outside = dot(v, n) > 0.0;                // the normal points into the room
                // From outside a room looks darker than the street, and the sky shows in the pane.
                float dark = outside ? 0.50 : 0.04, mirror = outside ? 0.13 + 0.65 * fresnel : 0.03 + 0.25 * fresnel, alpha = 1.0 - (1.0 - dark) * (1.0 - mirror);
                float3 c = (pow(sky, 2.2) * mirror + float3(0.02, 0.025, 0.03) * dark * (1.0 - mirror)) / alpha;
                if (w.style == W_ARCHED)
                {
                    float s = Hash3(floor(w.p.x / 0.33), floor(w.p.y / 0.35), 4.0);
                    c = pow(0.75 * (0.5 + 0.5 * cos(6.283 * (float3(0.0, 0.33, 0.67) + s))), 2.2); alpha = 0.72;
                }
                if (state == WIN_BROKEN) { c = lerp(c, float3(0.55, 0.64, 0.64), 0.6); alpha = max(alpha, 0.55); }       // dusty shards with bright edges, easy to see
                if (outside && state == WIN_SHUT)
                {
                    float3 closed = ClosedGlass(w, max(dot(v, n), 0.05), i.house.z, false);
                    float clear = i.house.w * (1.0 - smoothstep(CLEAR, CLOSED, away)), a = 1.0 - clear * (1.0 - alpha);
                    c = lerp(closed, c * alpha, clear) / a; alpha = a;
                }
                return float4(Finish(c, away), alpha);
            }
            ENDHLSL
        }
    }
}
