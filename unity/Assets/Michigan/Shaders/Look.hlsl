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

// The shine of a light, GGX as Godot does it. shine: what Godot calls SPECULAR.
float3 Gleam(float3 n, float3 toEye, float3 toSun, float3 color, float shadow, float rough, float shine)
{
    float nl = dot(n, toSun);
    if (nl <= 0 || shine <= 0) return 0;
    float nv = max(dot(n, toEye), 0.0001);
    float3 h = toEye + toSun;
    h *= rsqrt(max(dot(h, h), 0.0004));
    float lh = saturate(dot(toSun, h)), nh = saturate(dot(n, h)), alpha = rough * rough;
    float d = 1 + (alpha * alpha - 1) * nh * nh, spread = alpha * alpha / max(PI * d * d, 0.0001);
    float hidden = 0.5 / max(lerp(2 * nl * nv, nl + nv, alpha), 0.001), f0 = 0.16 * shine * shine, c = 1 - lh, c2 = c * c;
    // (Lights here are PI times what they are in Godot: see Sun.)
    return nl * spread * hidden * (f0 + (saturate(f0 * 16.5) - f0) * c2 * c2 * c) * shadow * color * PI;
}

// The sky mirrored in anything else: Sheen is this for a roughness of 1 and a shine of 0.5.
float3 SkyOn(float3 n, float3 toEye, float rough, float shine)
{
    float f0 = 0.16 * shine * shine, nv = max(dot(n, toEye), 0);
    float4 r = rough * float4(-1, -0.0275, -0.572, 0.022) + float4(1, 0.0425, 1.04, -0.04);
    float a = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
    return max(f0 * (-1.04 * a + r.z) + saturate(50 * f0) * (1.04 * a + r.w), 0) / 0.0157 * Sheen(lerp(reflect(-toEye, n), n, rough * rough));
}

// The light of lamps, fires and the flashlight (Lamps.cs): the few nearest ones, with the falloff of Godot's lamps. To be multiplied with the colour.
float _HandCount;
float4 _HandAt[4];        // place, how far it reaches
float4 _HandColor[4];
float4 _HandWay[4];       // where a flashlight points and the cosine of its edge; below -1: to all sides
float3 HandLight(float3 world, float3 n)
{
    float3 sum = 0; int count = (int)_HandCount;
    [loop] for (int k = 0; k < count; k++)
    {
        float3 to = _HandAt[k].xyz - world; float far = length(to), r = far / _HandAt[k].w;
        if (r >= 1) continue;
        to /= max(far, 0.0001); r *= r; r *= r; r = 1 - r;
        float much = r * r / max(far, 0.25) * (0.15 + 0.85 * saturate(dot(n, to)));
        if (_HandWay[k].w > -1) { float edge = max((1 - saturate(dot(-to, _HandWay[k].xyz))) / (1 - _HandWay[k].w), 0.001); much *= edge >= 1 ? 0 : 1 - pow(edge, 1.7); }
        sum += _HandColor[k].rgb * much;
    }
    // Several lamps close together would bleach the walls: what is brighter than a well lit room comes out less and less bright, its hue stays.
    float top = max(sum.r, max(sum.g, sum.b)); return top > 0.7 ? sum * ((0.7 + 0.6 * (1 - exp((0.7 - top) / 0.6))) / top) : sum;
}

float3 Finish(float3 c, float away)
{
    c = lerp(c, _HazeColor.rgb, smoothstep(_Haze.x, _Haze.y, away));
    return saturate(Filmic(c));
}

#endif
