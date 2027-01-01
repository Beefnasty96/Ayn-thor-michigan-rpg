// Windows of a wall (facade.gdshaderinc). Laid out by Facade.cs:
//   uv   = meters along the wall, meters above the ground floor
//   uv2  = number of the wall's first bay, bay width; (0, -length) if none
//   more = storey height, style + 32 * upper style + 1024 * first storey with windows + 65536 * bays, building id,
//          5 cm steps: 1024 * wall top above the ground floor + siding below it
#ifndef MICHIGAN_FACADE
#define MICHIGAN_FACADE

static const int W_NONE = 0, W_HOUSE = 1, W_SHUTTERS = 2, W_APARTMENT = 3, W_OFFICE = 4, W_PUNCHED = 5, W_SCHOOL = 6, W_ARCHED = 7, W_HIGH = 8, W_SHOP = 9, W_GARAGE = 10,
    W_GLASSHOUSE = 11, W_CURTAIN = 12, W_DECK = 13, W_BARN = 14, W_TRUCK = 15, W_FRONT = 16, W_SLIT = 17, W_BARRED = 18;
static const float BAY_MARGIN = 0.5;          // Facade.Margin

// What was done to a window, and what there is at a place in it.
static const int WIN_SHUT = 0, WIN_OPEN = 1, WIN_BROKEN = 2, WIN_CLEARED = 3;      // broken: glass still sticks out of the frame
static const int PART_FRAME = 0, PART_GLASS = 1, PART_HOLE = 2;

// Buildings one can look into (Insides.cs): building id, floors with an inside, how far the view has come up (0 to 1).
static const int OPEN_MOST = 16;
float4 _OpenIds[16];

struct Win
{
    int style;      // W_NONE away from windows
    float2 p;       // meters from the window's axis, meters above this storey's floor
    float3 size;    // width, sill height, head height
    float d;        // signed distance to the opening's edge, negative inside
    float bar;      // 1 on glazing bars
    int level;
    int bay;
    int number;     // counted round the building
};

float Hash3(float a, float b, float c) { return frac(sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453); }

float3 WindowSize(int st, float bw, float storey)
{
    float top = storey - 0.35;
    if (st == W_HOUSE || st == W_SHUTTERS) return float3(1.0, 0.85, min(2.15, top));
    if (st == W_APARTMENT) return float3(min(1.8, bw - 0.7), 0.75, min(2.2, top));
    if (st == W_OFFICE) return float3(min(1.9, bw - 0.7), 0.85, min(2.55, top));
    if (st == W_PUNCHED) return float3(1.15, 0.75, min(2.45, top));
    if (st == W_SCHOOL) return float3(min(2.6, bw - 1.0), 0.9, min(2.75, top));
    if (st == W_ARCHED || st == W_BARRED) return float3(1.3, 1.3, clamp(storey - 1.4, 2.4, 5.6));
    if (st == W_HIGH) return float3(2.2, storey - 1.7, storey - 0.8);
    if (st == W_SHOP) return float3(bw - 0.16, 0.4, min(2.6, top));
    if (st == W_GARAGE) return float3(min(2.7, bw - 0.4), 0.0, min(2.15, top));
    if (st == W_GLASSHOUSE) return float3(bw - 0.08, 0.35, storey - 0.1);
    if (st == W_CURTAIN) return float3(bw - 0.1, 0.25, storey - 0.55);
    if (st == W_DECK) return float3(bw - 0.6, 1.05, storey - 0.5);
    if (st == W_BARN) return float3(min(3.4, bw - 0.4), 0.0, min(3.2, top));
    if (st == W_FRONT) return float3(min(2.2, bw - 0.6), 0.65, min(2.5, top));
    if (st == W_SLIT) return float3(0.24, 1.0, min(2.0, top));
    return float3(min(3.8, bw - 0.5), 0.0, min(3.7, top));                        // W_TRUCK
}

bool IsGlass(int st) { return st != W_NONE && st != W_GARAGE && st != W_DECK && st != W_BARN && st != W_TRUCK; }

// top: wall top above the ground floor.
Win FindWindow(float2 uv, float2 uv2, float storey, int packed, float top)
{
    Win w = (Win)0;
    w.d = 10.0;
    int n = packed >> 16, first = (packed >> 10) & 63, floors = max((int)floor((top - 0.02) / storey + 0.5), 1);
    w.level = (int)floor(uv.y / storey);
    float along = (uv.x - BAY_MARGIN) / (uv2.y == 0.0 ? 1.0 : uv2.y);
    w.bay = (int)floor(along);
    w.number = (int)(uv2.x + 0.5) + w.bay;
    if (uv.x < 0.0 || uv.y < 0.0 || n == 0 || w.level >= floors || w.level < first || w.bay < 0 || w.bay >= n) return w;
    int st = w.level == 0 ? (packed & 31) : ((packed >> 5) & 31);
    if (st == W_NONE) return w;
    float bw = uv2.y;
    w.style = st;
    w.p = float2((frac(along) - 0.5) * bw, uv.y - (float)w.level * storey);
    w.size = WindowSize(st, bw, storey);
    float hw = w.size.x * 0.5;
    w.d = max(abs(w.p.x) - hw, max(w.size.y - w.p.y, w.p.y - w.size.z));
    if ((st == W_ARCHED || st == W_BARRED) && w.p.y > w.size.z - hw) w.d = length(float2(w.p.x, w.p.y - (w.size.z - hw))) - hw;
    // Glazing bars: half widths in meters.
    float mid = (w.size.y + w.size.z) * 0.5;
    if (st == W_HOUSE || st == W_SHUTTERS || st == W_PUNCHED) w.bar = max(step(abs(w.p.y - mid), 0.025), step(abs(w.p.x), 0.012));
    else if (st == W_APARTMENT) w.bar = step(abs(w.p.x), 0.03);
    else if (st == W_OFFICE || st == W_SCHOOL)
    {
        float k = max(floor(w.size.x / 1.15 + 0.5), 1.0);
        float f = abs(frac((w.p.x + hw) / w.size.x * k + 0.5) - 0.5) * w.size.x / k;
        w.bar = step(f, 0.025);
        if (st == W_SCHOOL) w.bar = max(w.bar, step(abs(w.p.y - w.size.z + 0.55), 0.02));
    }
    else if (st == W_ARCHED) w.bar = max(step(abs(w.p.x), 0.02), step(abs(frac(w.p.y / 0.7) - 0.5) * 0.7, 0.012));
    else if (st == W_BARRED) w.bar = max(step(abs(frac((w.p.x + hw) / 0.1625) - 0.5) * 0.1625, 0.013), step(abs(frac(w.p.y / 0.55) - 0.5) * 0.55, 0.018));
    else if (st == W_HIGH || st == W_GLASSHOUSE) w.bar = step(abs(frac((w.p.x + hw) / 0.73) - 0.5) * 0.73, 0.018);
    return w;
}

// Half width of the frame around the glass.
float FrameWidth(int st) { return (st == W_CURTAIN || st == W_SHOP || st == W_FRONT || st == W_GLASSHOUSE) ? 0.04 : 0.055; }

// Which of _OpenIds a building is, or -1.
int SlotOf(float id)
{
    for (int k = 0; k < OPEN_MOST; k++) if (_OpenIds[k].y > 0.0 && abs(_OpenIds[k].x - id) < 0.5) return k;
    return -1;
}

// (Windows that open and break come with the doors.)
int WindowState(Win w, int slot) { return WIN_SHUT; }

// What there is at a place inside the opening (w.d < 0), after what was done to the window.
int PartAt(Win w, int state) { return w.d > -FrameWidth(w.style) || w.bar > 0.5 ? PART_FRAME : PART_GLASS; }

// Blinds or curtains in some windows: 1 where cloth covers the glass.
float Curtain(Win w, float own)
{
    if (w.style != W_HOUSE && w.style != W_SHUTTERS && w.style != W_APARTMENT && w.style != W_PUNCHED && w.style != W_OFFICE) return 0.0;
    float r = Hash3((float)w.bay, (float)w.level, own), h = w.size.z - w.size.y;
    if (w.style == W_OFFICE || w.style == W_PUNCHED) return step(0.55, r) * step(w.size.z - h * frac(r * 7.3) * 0.7, w.p.y);   // blinds, part way down
    if (r < 0.45) return 0.0;
    float open = 0.16 + 0.12 * frac(r * 5.1);                                       // drapes at the sides
    return step(w.size.x * (0.5 - open), abs(w.p.x));
}

float3 Cloth(Win w, float own) { return lerp(float3(0.82, 0.80, 0.74), float3(0.62, 0.66, 0.70), Hash3((float)w.level, own, 3.0)) * 0.92; }

// The light (linear) from a window that you can't look into: plain blue glass, darker or lighter from window to window, with a
// slanting gleam. facing: 1 when looked at straight on.
float3 ClosedGlass(Win w, float facing, float own, bool cloth)
{
    float pane = Hash3((float)w.bay + 7.0, (float)w.level, own);
    float3 glass = lerp(float3(0.23, 0.33, 0.42), float3(0.34, 0.46, 0.56), pane);
    if (w.style == W_ARCHED)
    {
        // Stained glass.
        float s = Hash3(floor(w.p.x / 0.33), floor(w.p.y / 0.35), 4.0);
        glass = 0.60 * (0.5 + 0.5 * cos(6.283 * (float3(0.0, 0.33, 0.67) + s)));
    }
    else
    {
        float gleam = frac((w.p.x + w.p.y * 0.55) / 2.6 + pane), side = 1.0 - facing;
        glass += 0.10 * (step(gleam, 0.16) + step(abs(gleam - 0.23), 0.025));
        glass = lerp(glass, float3(0.62, 0.74, 0.85), 0.65 * side * side * side);
    }
    if (cloth) glass = lerp(Cloth(w, own) * 0.72, glass, 0.18);
    return FromSRGB(glass) * 0.95;
}

// Garage, barn and truck doors, sRGB.
float3 BigDoor(Win w, float own)
{
    float r = Hash3(own, 8.0, 1.0);
    float3 c = float3(0.84, 0.84, 0.82);
    if (w.style == W_BARN)
        c = r < 0.45 ? float3(0.42, 0.14, 0.11) : (r < 0.65 ? float3(0.40, 0.31, 0.24) : (r < 0.85 ? float3(0.22, 0.30, 0.25) : float3(0.24, 0.24, 0.25)));
    else if (r > 0.55)
        c = r < 0.70 ? float3(0.76, 0.70, 0.60) : (r < 0.80 ? float3(0.36, 0.28, 0.23) : (r < 0.90 ? float3(0.42, 0.46, 0.50) : float3(0.55, 0.36, 0.22)));
    float hw = w.size.x * 0.5;
    if (w.style == W_BARN)
    {
        float h = w.size.z, x = abs(w.p.x) - hw * 0.5;                          // two leaves, each with an X brace
        float edge = min(min(hw * 0.5 - abs(x), h - w.p.y), w.p.y), brace = abs(abs(x) / (hw * 0.5) - abs(w.p.y / h * 2.0 - 1.0)) * 0.5;
        return lerp(c * (0.9 + 0.1 * step(0.08, frac(w.p.x / 0.2))), float3(0.88, 0.87, 0.83), max(step(edge, 0.12), step(brace, 0.07)));
    }
    float panel = w.style == W_GARAGE ? 0.54 : 0.45;
    c *= 1.0 - 0.35 * step(frac(w.p.y / panel), 0.05);
    if (w.style == W_GARAGE)
    {
        float2 f = abs(float2(frac((w.p.x + hw) / (w.size.x / 4.0)), frac(w.p.y / panel)) - 0.5);
        c *= 1.0 - 0.10 * step(max(f.x, f.y), 0.36);
    }
    return c;
}

#endif
