// Godot's ProceduralSkyMaterial with the colors of main.gd: a glow round the sun, but no disk.
Shader "Michigan/Sky"
{
    Properties
    {
        _Top ("Top", Color) = (0.32, 0.52, 0.80)
        _Horizon ("Horizon", Color) = (0.70, 0.78, 0.86)
        _Bottom ("Bottom of the ground", Color) = (0.25, 0.28, 0.25)
        _Sun ("Sun", Color) = (1.0, 0.97, 0.9)
    }
    SubShader
    {
        Tags { "Queue" = "Background" "RenderType" = "Background" "PreviewType" = "Skybox" }
        Cull Off ZWrite Off
        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Look.hlsl"
            CBUFFER_START(UnityPerMaterial)
                float4 _Top, _Horizon, _Bottom, _Sun;  // Unity hands them over in linear light
            CBUFFER_END

            struct Pixel { float4 clip : SV_POSITION; float3 way : TEXCOORD0; };
            Pixel Vert(float3 at : POSITION) { Pixel o; o.clip = TransformObjectToHClip(at); o.way = at; return o; }

            float4 Frag(Pixel i) : SV_Target
            {
                float3 d = normalize(i.way);
                float down = acos(clamp(d.y, -1, 1));  // angle from straight up
                float3 c;
                if (d.y >= 0)
                {
                    float up = 1 - down / HALF_PI;
                    c = lerp(_Horizon.rgb, _Top.rgb, saturate(1 - pow(max(1 - up, 0), 1 / 0.15)));
                    float a = acos(clamp(dot(d, _MainLightPosition.xyz), -1, 1)) / radians(30);
                    if (a < 1) c = lerp(_Sun.rgb, c, saturate(1 - pow(1 - a, 1 / 0.15)));
                }
                else
                    c = lerp(_Horizon.rgb, _Bottom.rgb, saturate(1 - pow(max(1 - (down - HALF_PI) / HALF_PI, 0), 1 / 0.02)));
                return float4(saturate(Filmic(c)), 1);
            }
            ENDHLSL
        }
    }
}
