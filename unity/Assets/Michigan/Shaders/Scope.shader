// What one sees through a rifle scope (scope.gdshader): a round picture, black around it, and the reticle. Drawn over the whole screen.
Shader "Michigan/Scope"
{
    Properties { [HideInInspector] _MainTex ("", 2D) = "white" {} _Mark ("0 duplex, 1 mil dots, 2 chevron, 3 ring with a dot", Float) = 0 _Size ("Pixels of the screen", Vector) = (1920, 1080, 0, 0) _Where ("From the middle, pixels", Vector) = (0, 0, 0, 0) _Mil ("Pixels in a thousandth", Float) = 10 _Radius ("Pixels", Float) = 500 }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        Pass
        {
            Cull Off ZWrite Off ZTest Always Blend SrcAlpha OneMinusSrcAlpha
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "UnityCG.cginc"
            float _Mark, _Mil, _Radius; float4 _Size, _Where;
            struct Pixel { float4 clip : SV_POSITION; float2 uv : TEXCOORD0; };
            Pixel Vert(appdata_base v) { Pixel o; o.clip = UnityObjectToClipPos(v.vertex); o.uv = float2(v.texcoord.x, 1.0 - v.texcoord.y); return o; }
            float Bar(float x, float wide) { return 1.0 - smoothstep(wide - 0.5, wide + 0.5, abs(x)); }
            float4 Frag(Pixel i) : SV_Target
            {
                float2 p = (i.uv - 0.5) * _Size.xy - _Where.xy; float r = length(p), lines = max(_Size.y / 1080.0, 0.6), black = 0, red = 0, mil = _Mil;
                if (_Mark < 0.5)
                {
                    float thick = _Radius * 0.30; black = max(Bar(p.x, lines * 0.9), Bar(p.y, lines * 0.9)); black = max(black, max(Bar(p.x, lines * 3.6) * step(thick, abs(p.y)), Bar(p.y, lines * 3.6) * step(thick, abs(p.x))));
                }
                else if (_Mark < 1.5)
                {
                    black = max(Bar(p.x, lines * 0.8), Bar(p.y, lines * 0.8));
                    for (int a = 0; a < 2; a++) { float2 q = a == 0 ? p : p.yx; float n = clamp(round(q.y / mil), -5.0, 5.0); if (n != 0.0) black = max(black, 1.0 - smoothstep(lines * 3.4 - 0.7, lines * 3.4 + 0.7, length(float2(q.x, q.y - n * mil)))); black = max(black, Bar(q.x, lines * 3.6) * step(5.6 * mil, abs(q.y))); }      // a dot for every mil, at any power
                }
                else if (_Mark < 2.5)
                {
                    // The tip is what it aims at, the lines under it are for farther away.
                    float w = 1.6 * mil, d = abs(p.y - abs(p.x) * 1.5 - 0.35 * mil); red = (1.0 - smoothstep(0.42 * mil, 0.42 * mil + 1.2, d)) * step(abs(p.x), w * 0.55) * step(0.0, p.y + 1.0); black = Bar(p.x, lines * 0.9) * step(2.2 * mil, p.y) * step(p.y, 9.0 * mil);
                    for (int k = 0; k < 4; k++) black = max(black, Bar(p.y - (2.9 + k * 1.7) * mil, lines * 0.9) * step(abs(p.x), (1.5 - k * 0.28) * mil));
                }
                else
                {
                    float2 u = abs(p) / max(r, 0.001); black = max(Bar(p.x, lines * 0.9), Bar(p.y, lines * 0.9)) * step(7.0 * mil, r); red = max(1.0 - smoothstep(0.35 * mil, 0.35 * mil + 1.2, r), Bar(r - 5.0 * mil, max(0.32 * mil, lines)) * step(0.45, u.x + u.y - 0.45));
                }
                float inside = 1.0 - smoothstep(_Radius - 2.0, _Radius + 2.0, r), shade = smoothstep(_Radius * 0.86, _Radius, r) * 0.85; float3 c = inside > 0.5 && red > 0.0 ? lerp(0.0, float3(1.0, 0.015, 0.005), red) : 0.0005;
                return float4(c, max(1.0 - inside, max(max(black * 0.95, red), shade)));
            }
            ENDHLSL
        }
    }
}
