// Power lines: ribbons that turn to the eye (wire.gdshader). Where a wire is thinner than a pixel it is drawn one pixel wide and lets
// more shine through instead, so that it neither flickers nor breaks up. normal = along the wire, uv = (side: -1 or 1, radius).
Shader "Michigan/PowerWire"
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
            #include "Look.hlsl"

            struct Pixel { float4 clip : SV_POSITION; nointerpolation float solid : TEXCOORD0; float away : TEXCOORD1; };

            Pixel Vert(float3 at : POSITION, float3 along : NORMAL, float2 uv : TEXCOORD0)
            {
                Pixel o;
                float3 eye = GetCameraPositionWS(), way = TransformObjectToWorld(at) - eye;
                o.away = length(way);
                float pixel = 2.0 * o.away / (abs(UNITY_MATRIX_P._m11) * _ScreenParams.y), wide = max(2.0 * uv.y, 1.25 * pixel);
                o.solid = saturate(2.0 * uv.y / wide);
                float3 side = cross(along, way);
                o.clip = TransformWorldToHClip(eye + way + side / max(length(side), 0.0001) * uv.x * wide * 0.5);
                return o;
            }

            float4 Frag(Pixel i) : SV_Target { return float4(Finish(float3(0.012, 0.012, 0.014), i.away), max(i.solid, 0.10) * 0.95); }
            ENDHLSL
        }
    }
}
