// The inside of buildings (interior.gdshader). color.rgb = tint (sRGB), color.a = material (Surfaces.cs).
//   uv = meters along and up the surface (along x and y of the building for floors and ceilings).
//   Outside walls seen from inside (more.x > 0): the windows of Facade.hlsl, whose glass is a hole. Only these are drawn with _HOLES,
//   as a shader that can leave holes keeps the chip from skipping what is hidden.
//   Walls between rooms: uv2 = 1, skirting board (RoomFinish.Skirting); outside walls have that in more.w.
//   _CELLAR: dark but for its own lamps. uv2.x = 2 + n: lamp n itself.
Shader "Michigan/Inside"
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
            #pragma shader_feature_local _ _HOLES _CELLAR
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float _Unused;
                #include "CellarVars.hlsl"
            CBUFFER_END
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
                nointerpolation int3 kind : TEXCOORD4;         // material, skirting, windows (more.y)
                nointerpolation float3 surface : TEXCOORD5;
            #ifdef _HOLES
                nointerpolation float4 house : TEXCOORD6;      // storey, top, bay, bay width
                nointerpolation int slot : TEXCOORD7;
            #endif
            #ifdef _CELLAR
                float3 place : TEXCOORD6;
                nointerpolation int lamp : TEXCOORD7;
            #endif
            };

            Pixel Vert(Vertex v)
            {
                Pixel o = (Pixel)0;
                o.world = TransformObjectToWorld(v.at);
                o.clip = TransformWorldToHClip(o.world);
                o.normal = v.normal; o.uv = v.uv;
                o.tint = float4(v.color.rgb, v.more.z - 977.0 * floor(v.more.z / 977.0));
                int layer = LayerOf(v.color.a);
                float steps = floor(v.more.w / 1024.0);
                int skirt = v.more.x > 0.0 ? (int)(v.more.w - steps * 1024.0 + 0.5) : (v.uv2.x > 0.5 && v.uv2.x < 1.5 ? (int)(v.uv2.y + 0.5) : 4);
                o.kind = int3(layer, skirt, (int)(v.more.y + 0.5));
                o.surface = SURFACE[layer];
            #ifdef _HOLES
                o.house = float4(max(v.more.x, 0.5), steps * 0.05, v.uv2);
                o.slot = SlotOf(v.more.z);
            #elif defined(_CELLAR)
                o.place = float3(v.at.x, v.at.y, 1000.0 - v.at.z);
                o.lamp = (int)(v.uv2.x + 0.5) - 2;
            #endif
                return o;
            }

            #include "CellarLight.hlsl"

            float4 Frag(Pixel i) : SV_Target
            {
                float2 uv = i.uv, dx = ddx(uv), dy = ddy(uv);
                int layer = i.kind.x, skirt = i.kind.y;
                float lit = 0.0;
            #ifdef _HOLES
                uv.y -= i.house.x * floor(uv.y / i.house.x);              // each storey starts at its own floor
            #endif
                float3 c = SurfaceAt(layer, i.surface.xy, i.tint.rgb, uv, dx, dy), n = i.normal;
                // Skirting boards: white, wood, dark, rubber.
                if (skirt < 4 && uv.y < 0.11)
                {
                    c = skirt == 0 ? float3(0.90, 0.89, 0.86) : (skirt == 1 ? float3(0.50, 0.33, 0.19) : (skirt == 2 ? float3(0.22, 0.20, 0.19) : float3(0.52, 0.53, 0.54)));
                    c *= 1.0 - 0.45 * smoothstep(0.085, 0.108, uv.y);
                }
            #ifdef _HOLES
                // The same windows as outside. The glass is a hole: you see the real street through it.
                Win w = FindWindow(i.uv, i.house.zw, i.house.x, i.kind.z, i.house.y);
                if (w.style != W_NONE && w.d < 0.0)
                {
                    if (!IsGlass(w.style)) c = BigDoor(w, i.tint.a) * 0.8;
                    else if (PartAt(w, WindowState(w, i.slot)) == PART_FRAME) c = 0.93;
                    else if (Curtain(w, i.tint.a) > 0.5) { c = Cloth(w, i.tint.a); lit = 0.25; }
                    else discard;
                }
                else if (w.style != W_NONE && w.d < 0.09 && IsGlass(w.style)) c = 0.95;
            #endif
                c = lerp(dot(c, float3(0.3, 0.59, 0.11)).xxx, c, 0.86);   // real paint is duller than the palette
                float3 albedo = pow(saturate(c), 2.2), toEye = GetCameraPositionWS() - i.world;
                float away = length(toEye);
            #ifdef _CELLAR
                float3 light = CellarLight(i.place, float3(n.x, n.y, -n.z));
                if (i.lamp >= 0) { light = float3(1.0, 0.92, 0.76) * lerp(0.10, 1.25, saturate(Lamp(i.lamp))); albedo = max(albedo, 0.8); }
                light *= albedo;
            #else
                // No light of the sky indoors: a warm one from the ceiling, darker towards the floor like in real rooms.
                float base = (n.y > 0.5 ? 1.0 : (n.y < -0.5 ? 0.85 : 0.6 + 0.25 * saturate(uv.y / 3.2))) + lit;
                float3 light = albedo * float3(1.0, 0.93, 0.82) * base;
                // The sun through the windows.
                Light sun = GetMainLight();
                if (dot(n, sun.direction) > 0.0)
                {
                    // (As if it lay a little deeper: the walls outside stand a little further in for their shadow, and let a thin line of sun in at the corners.)
                    float shadow = lerp(MainLightRealtimeShadow(TransformWorldToShadowCoord(i.world + n * 0.2 - sun.direction * 1.2)), 1, GetMainLightShadowFade(i.world));
                    // (Farther away than there are shadows it would shine through the roof.)
                    shadow *= 1.0 - GetMainLightShadowFade(i.world);
                    light += albedo * Sun(n, toEye / away, sun.direction, sun.color, shadow, i.surface.z);
                }
            #endif
                light += albedo * HandLight(i.world, n);
                return float4(Finish(light, away), 1);
            }
            ENDHLSL
        }
    }
}
