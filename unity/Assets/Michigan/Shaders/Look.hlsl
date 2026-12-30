// The light, the haze and the tones of the Godot game (main.gd _make_environment, shaders/sunlight.gdshaderinc), for every
// shader of the world: light = Sunlight(...); return Finish(colour * light, how far away).
// The tone curve is applied right here and not in a pass over the whole screen, which costs a phone's chip a lot.
#ifndef MICHIGAN_LOOK
#define MICHIGAN_LOOK

float4 _HazeColor;        // linear
float4 _Haze;             // where it begins and ends, meters
float4 _ShadeColor;       // light in the shade: from all around, linear, ready to use ...
float4 _SkyLight;         // ... and from the sky above

// What a flat color picked in Godot is in linear light.
float3 FromSRGB(float3 c) { return pow(max(c, 0), 2.2); }

// Godot's "Filmic" curve with its white at 1.
float3 Filmic(float3 c)
{
    const float A = 0.88, B = 0.6, C = 0.1, D = 0.2, E = 0.01, F = 0.3;
    float3 t = (c * (A * c + C * B) + D * E) / (c * (A * c + B) + D * F) - E / F;
    const float white = (A + C * B + D * E) / (A + B + D * F) - E / F;
    return t / white;
}

float3 Ambient(float3 n) { return _ShadeColor.rgb + _SkyLight.rgb * (0.5 + 0.5 * n.y); }

// The little of the sky that even dull ground mirrors, as Godot does it for a roughness of 1: the sky above, blurred, times 0.016.
float3 Sheen(float3 n) { return float3(0.0019, 0.0044, 0.0097) * (0.5 + 0.5 * n.y); }

// Burley's diffuse light, as Godot does it. rough: from 0 to 1.
float3 Sun(float3 n, float3 toEye, float3 toSun, float3 color, float shadow, float rough)
{
    float nl = dot(n, toSun);
    if (nl <= 0) return 0;
    float nv = max(dot(n, toEye), 0.0001);
    float3 h = toEye + toSun;
    h *= rsqrt(max(dot(h, h), 0.0004));
    float lh = saturate(dot(toSun, h));
    float edge = 2 * lh * lh * rough - 0.5, a = 1 - nl, b = 1 - min(nv, 1);
    float a2 = a * a, b2 = b * b;
    return (1 + edge * a2 * a2 * a) * (1 + edge * b2 * b2 * b) * nl * shadow * color;
}

float3 Finish(float3 c, float away)
{
    c = lerp(c, _HazeColor.rgb, smoothstep(_Haze.x, _Haze.y, away));
    return saturate(Filmic(c));
}

#endif
