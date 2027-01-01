// The light of a basement's own lamps (cellar.gdshaderinc of the Godot game).
#ifdef _CELLAR
float Lamp(int i)
{
    float p = _Power[i];
    if (p >= 0.0) return p;
    float t = _Time.y * 9.0 + (float)i * 17.0;
    float on = step(0.32, frac(sin(floor(t)) * 43758.5)) * (0.75 + 0.25 * frac(sin(floor(t * 3.1)) * 9631.7));
    return -p * lerp(on, 1.0, step(0.45, frac(_Time.y * 0.13 + (float)i * 0.37)));      // in fits
}

// p: place in the tile, n: the way the surface faces there.
float3 CellarLight(float3 p, float3 n)
{
    float2 d = p.xz - _Frame.xy, ey = float2(-_Frame.w, _Frame.z);
    float3 at = float3(dot(d, _Frame.zw), p.y, dot(d, ey)), face = float3(dot(n.xz, _Frame.zw), n.y, dot(n.xz, ey));
    float2 q = at.xz + face.xz * 0.10;
    int room = 0, rooms = (int)_Counts.x, lamps = (int)_Counts.y;
    for (int i = 1; i < rooms; i++) { float4 r = _Rooms[i]; if (q.x > r.x && q.y > r.y && q.x < r.z && q.y < r.w) room = i; }
    float sum = 0.0;
    for (int k = 0; k < lamps; k++)
    {
        if ((int)(_Lamps[k].w + 0.5) != room) continue;
        float3 to = _Lamps[k].xyz - at;
        float away = dot(to, to), toward = dot(face, to) * rsqrt(max(away, 0.01));
        sum += Lamp(k) * (0.22 + 0.78 * max(toward, 0.0)) / (1.0 + away * 0.16);
    }
    return float3(0.022, 0.024, 0.028) + float3(1.0, 0.86, 0.67) * 0.95 * (1.0 - exp(-1.25 * sum));       // many lamps don't dazzle
}
#endif
