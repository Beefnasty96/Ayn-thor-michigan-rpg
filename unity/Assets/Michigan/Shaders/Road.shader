// Roads, paths, railways, sidewalks and bridges (road.gdshader, laid.gdshaderinc).
//   color.rgb = surface, color.a = 0.5 centre line, 1.0 railway,
//   one way: 0.3 lane lines, 0.1 / 0.2 highway along / against the line: lane and edge lines
//   uv  = meters from the middle, meters along the road
//   uv2 = drawing order where roads cross, 100 * surface + half width
//         (surface 0 asphalt, 1 concrete slabs, 2 dirt or gravel with uneven edges,
//         color.a > 0.01 on concrete: slabs are square, the pavement downtown,
//         3 crosswalk paint: bars where color.a < 0.5, else two lines, 4 airfields: slabs of six meters)
Shader "Michigan/Road"
{
    Properties { [NoScaleOffset] _Ground ("Ground textures", 2DArray) = "" {} }
    SubShader
    {
        // Before the ground, which is then only drawn where no road is.
        Tags { "RenderPipeline" = "UniversalPipeline" "RenderType" = "Opaque" "Queue" = "Geometry+5" }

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
            #pragma multi_compile_fragment _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Look.hlsl"

            #include "Laid.hlsl"

            float4 Frag(Pixel i) : SV_Target
            {
                float3 c = i.color.rgb; float paint = i.color.a; float2 uv = i.uv.xy;
                float surface = floor(i.uv.w / 100.0 + 0.0001), halfWide = i.uv.w - surface * 100.0, edge = halfWide - abs(uv.x);
                float2 gx = ddx(i.ground), gy = ddy(i.ground);
                float across = fwidth(uv.x), px = across + fwidth(uv.y), detail = 1.0 - smoothstep(0.03, 0.10, px);
                if (surface > 3.5)
                    c *= 0.96 * Slabs(uv + 5000.0, 6.1, 0.55, 1.0 - smoothstep(0.05, 0.22, px));
                else if (surface > 2.5)
                {
                    float on = paint < 0.5 ? step(frac(uv.y / 1.22), 0.5) : step(edge, 0.3);
                    clip(on - 0.5);
                }
                else if (surface > 1.5)
                {
                    // Dirt and gravel with uneven edges. (The color is in the vertices.)
                    float f = Facet(i.ground, 1.25);
                    clip(edge - (f - 0.35) * 0.6);
                    float3 grit = GroundAt(f > 0.5 ? GRAVEL : DIRT, i.ground, gx, gy) / (f > 0.5 ? L_GRAVEL : L_DIRT);
                    c *= 0.92 * lerp(dot(grit, float3(0.30, 0.59, 0.11)).xxx, grit, 0.3);
                }
                else if (surface > 0.5)
                {
                    bool square = paint > 0.01;                                  // pavement downtown
                    c *= (square ? 0.96 : 0.90) * Slabs(float2(square ? uv.x : uv.x + 40.0, uv.y), float2(square ? 1.5 : 100.0, 1.5), square ? 0.12 : 0.40, detail);
                }
                else
                {
                    c *= 1.16;
                    if (px < 0.5) c *= GroundAt(ASPHALT, i.ground, gx, gy) / L_ASPHALT;
                    if (paint > 0.05 && paint < 0.4)
                    {
                        // One-way: white dashes between lanes, on highways yellow left and white right edge lines.
                        float lanes = max(1.0, round((2.0 * halfWide - 3.5) / 3.7));
                        float side = paint > 0.15 && paint < 0.25 ? -uv.x : uv.x;  // to the right
                        float highway = step(paint, 0.25), lane = lanes > 1.5 ? 3.66 : 4.3;
                        float x = side + highway * 0.95 + lanes * lane * 0.5;    // from the left line; the shoulder is wider on the right
                        float wide = max(0.07, 0.6 * across), k = round(x / lane);
                        float on = 1.0 - smoothstep(wide * 0.8, wide * 1.2, abs(x - k * lane));
                        float inner = step(0.5, k) * step(k, lanes - 0.5), between = inner * step(0.75, frac(uv.y / 12.0));
                        float edges = highway * step(0.0, k + 0.5) * step(k, lanes + 0.5) * (1.0 - inner);
                        float3 mark = highway * step(k, 0.5) > 0.5 ? float3(0.85, 0.68, 0.18) : float3(0.82, 0.82, 0.80);
                        c = lerp(c, mark, on * max(between, edges) * min(1.0, 0.09 / wide));
                    }
                    else if (paint > 0.4 && paint < 0.75)
                        // Dashed yellow centre line.
                        c = lerp(c, float3(0.85, 0.68, 0.18), (1.0 - step(0.12, abs(uv.x))) * step(0.45, frac(uv.y / 12.0)));
                }
                if (surface < 0.5 && paint > 0.75)
                {
                    // Two steel rails on gravel with sleepers.
                    c = lerp(c, float3(0.22, 0.16, 0.11), step(0.6, frac(uv.y / 0.65)) * (1.0 - step(1.25, abs(uv.x))));
                    c = lerp(c, float3(0.55, 0.55, 0.58), 1.0 - step(0.06, abs(abs(uv.x) - 0.72)));
                }
                return Lit(c, i);
            }
            ENDHLSL
        }

        // Only for bridges: roads lie flat on the ground.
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
            float4 Vert(float3 at : POSITION) : SV_POSITION
            {
                return ApplyShadowClamping(TransformWorldToHClip(ApplyShadowBias(TransformObjectToWorld(at), _LightDirection, _LightDirection)));
            }
            float4 Frag() : SV_Target { return 0; }
            ENDHLSL
        }
    }
}
