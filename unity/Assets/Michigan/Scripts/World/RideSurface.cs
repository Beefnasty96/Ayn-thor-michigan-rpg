using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What feet and wheels are on (ride_surface.gd). Roads are drawn a little above the ground and aren't solid themselves:
    /// whoever stands on one asks here for the height of the road, sidewalk or bridge deck under a place. Also knows where the
    /// water is. Build is for worker threads, Sample is a cheap look.
    public sealed class RideSurface
    {
        const double Cell = 16, Margin = 1.4, WaterCell = 32, Ramp = 0.45, ShoulderWidth = 1.2, CurbHeight = 0.13;
        const int Stride = 11;                         // ax ay bx by az bz half lift edge, and of a bridge how far its deck reaches to the left and right
        const float Shoulder = 2, Bridge = 3;

        public struct Surface { public float Height; public Vector3 Normal; public bool OnRoad; }   // Normal: in the scene, z to the north
        public struct Wet { public float Level; public Vector2 Current; public char Kind; }          // Current: m/s to the east and south

        sealed class Body { public Box Box; public Water Water; public Dictionary<Vector2Int, List<int>> Cells = new Dictionary<Vector2Int, List<int>>(); }

        public float[] Pieces; public StreetEdges Edges; public string[] Ways;                     // Ways: what each piece is made of, see Footing
        readonly Dictionary<Vector2Int, List<int>> grid = new Dictionary<Vector2Int, List<int>>(); readonly List<Body> waters = new List<Body>();

        static int Floor(double x) => (int)Math.Floor(x);
        static void Put(Dictionary<Vector2Int, List<int>> d, Vector2Int k, int id)
        {
            if (!d.TryGetValue(k, out var l)) d[k] = l = new List<int>();
            if (l.Count == 0 || l[l.Count - 1] != id) l.Add(id);       // (ids come in order)
        }

        /// around: the roads of the next tiles, which reach into this one.
        public static RideSurface Build(TileMap map, StreetEdges edges, List<Road> around = null)
        {
            var o = new RideSurface { Edges = edges }; var seg = new List<float>(); var ways = new List<string>(); IEnumerable<Road> roads = map.Roads;
            if (map.Walks != null && map.Walks.Bays.Count > 0)
            {
                // Overlooks beside the wooden walks are short wide bridges.
                var all = new List<Road>(map.Roads); roads = all;
                foreach (var b in map.Walks.Bays)
                {
                    Vector2 mid = b.P + b.Out * b.Size.y * 0.5f, side = b.Way * b.Size.x * 0.5f; double d = b.Slope * b.Size.x * 0.5;
                    all.Add(new Road { Class = "path", Width = b.Size.y, Bridge = true, Name = "", Points = new[] { mid - side, mid + side }, Z = new[] { b.Z - d, b.Z + d } });
                }
            }
            if (around != null) { var all = new List<Road>(roads); foreach (var r in around) if (!r.Bridge && Box.Of(r.Points).Grow(r.Width * 0.5 + Margin).Meets(Box.Tile)) all.Add(r); roads = all; }
            foreach (var r in roads)
            {
                if (r.IsWater || r.Points.Length < 2) continue;
                float half = (float)(r.Width * 0.5), lift = (float)RoadStyle.Of(r.Class).Lift;
                var deck = r.Bridge ? BridgeEnds.DeckOf(r) : null;
                IReadOnlyList<Vector2> pts = deck != null ? deck.Points : (IReadOnlyList<Vector2>)r.Points;
                for (int q = 0; q < pts.Count - 1; q++)
                {
                    Vector2 a = pts[q], b = pts[q + 1]; double length = Shapes.Distance(a, b);
                    if (length < 0.01) continue;
                    ways.Add(Footing.OfRoad(r));
                    int id = seg.Count / Stride; double reach = r.Width * 0.5 + Margin;
                    if (deck == null) seg.AddRange(new[] { a.x, a.y, b.x, b.y, (float)r.Z[q], (float)r.Z[q + 1], half, lift, r.Shoulders ? Shoulder : 0, half, half });
                    else
                    {
                        float left = Math.Min(deck.Left[q], deck.Left[q + 1]), right = Math.Min(deck.Right[q], deck.Right[q + 1]);
                        seg.AddRange(new[] { a.x, a.y, b.x, b.y, deck.Z[q], deck.Z[q + 1], half, lift, Bridge, left, right });
                        reach = Math.Max(reach, Math.Max(left, right));
                    }
                    int steps = Math.Max(1, (int)Math.Ceiling(length / Cell)); var aside = new Vector2((float)reach, (float)reach);
                    for (int k = 0; k < steps; k++)
                    {
                        Vector2 s0 = Shapes.Lerp(a, b, (double)k / steps), s1 = Shapes.Lerp(a, b, (double)(k + 1) / steps), lo = Vector2.Min(s0, s1) - aside, up = Vector2.Max(s0, s1) + aside;
                        for (int y = Floor(lo.y / Cell); y <= Floor(up.y / Cell); y++)
                        for (int x = Floor(lo.x / Cell); x <= Floor(up.x / Cell); x++) Put(o.grid, new Vector2Int(x, y), id);
                    }
                }
            }
            o.Pieces = seg.ToArray(); o.Ways = ways.ToArray();
            foreach (var w in map.Waters)
            {
                if (w.Triangles.Length == 0) continue;
                var b = new Body { Water = w }; Vector2 lo = Corner(w, w.Triangles[0]), up = lo;
                for (int q = 0; q < w.Triangles.Length; q += 3)
                {
                    Vector2 p0 = Corner(w, w.Triangles[q]), p1 = Corner(w, w.Triangles[q + 1]), p2 = Corner(w, w.Triangles[q + 2]);
                    Vector2 low = Vector2.Min(Vector2.Min(p0, p1), p2), high = Vector2.Max(Vector2.Max(p0, p1), p2);
                    lo = Vector2.Min(lo, low); up = Vector2.Max(up, high);
                    for (int y = Floor(low.y / WaterCell); y <= Floor(high.y / WaterCell); y++)
                    for (int x = Floor(low.x / WaterCell); x <= Floor(high.x / WaterCell); x++) Put(b.Cells, new Vector2Int(x, y), q);
                }
                b.Box = new Box { At = lo, Size = up - lo };
                o.waters.Add(b);
            }
            return o;
        }

        static Vector2 Corner(Water w, int k) => new Vector2(w.Corners[k * 5], w.Corners[k * 5 + 1]);

        /// The surface at (u, v) of the tile. `from`: the height of the foot or wheel that asks, which decides between being on a
        /// bridge and under it.
        public Surface Sample(TileData t, double u, double v, double from)
        {
            const double e = 0.4;
            double ground = t.HeightAt(u, v);
            double gx = (double)t.HeightAt(u + e, v) - t.HeightAt(u - e, v), gz = (double)t.HeightAt(u, v + e) - t.HeightAt(u, v - e);
            double lift = 0, top = double.NegativeInfinity; bool onRoad = false; var seg = Pieces; var here = new Vector2((float)u, (float)v);
            if (grid.TryGetValue(new Vector2Int(Floor(u / Cell), Floor(v / Cell)), out var list))
                foreach (int id in list)
                {
                    int o = id * Stride;
                    var a = new Vector2(seg[o], seg[o + 1]); var ab = new Vector2(seg[o + 2], seg[o + 3]) - a;
                    double half = seg[o + 6], up = seg[o + 7], all = Shapes.Dot(ab, ab), on = Shapes.Dot(here - a, ab) / all;
                    if (seg[o + 8] == Bridge)
                    {
                        double side = Shapes.Cross(ab, here - a), wide = side > 0 ? seg[o + 10] : seg[o + 9], length = Math.Sqrt(all), aside = Math.Abs(side) / length;
                        // Only the piece one is on (a little more, for bends), or a steep deck would go up in steps.
                        if (aside > Math.Max(half + 0.2, wide) || Math.Max(-on, on - 1) * length > 0.8) continue;
                        double z = Shapes.Lerp(seg[o + 4], seg[o + 5], on) + up;
                        if (aside > half && wide > half + 1) z += CurbHeight * Math.Min((aside - half) / Ramp, 1);
                        if (from > z - 0.9 && z > top) { top = z; onRoad |= aside <= half + 0.2; }
                        continue;
                    }
                    double over = Shapes.Distance(here, a + ab * (float)Shapes.Clamp(on, 0, 1)) - half;
                    if (over > Margin) continue;
                    if (over <= 0) { lift = Math.Max(lift, up); onRoad = true; continue; }
                    lift = Math.Max(lift, up * (1 - Math.Min(over / (seg[o + 8] == Shoulder ? ShoulderWidth : Ramp), 1)));
                }
            double bay = StreetParking.LiftAt(Edges, here);
            if (bay >= 0) { lift = bay; onRoad = true; }          // (A path that crosses one ends at its curb.)
            // Paths too lie on the raised ground behind a curb.
            lift = Math.Max(lift, Edges.LiftAt(here, 0.15));
            if (top > ground + lift) return new Surface { Height = (float)top, Normal = Vector3.up, OnRoad = onRoad };
            return new Surface { Height = (float)(ground + lift), Normal = new Vector3((float)-gx, (float)(2 * e), (float)gz).normalized, OnRoad = onRoad };
        }

        /// Is there a road or path, or is it so close beside one? (Not on bridges.)
        public bool OnRoad(Vector2 p, double beside = 1.6)
        {
            if (!grid.TryGetValue(new Vector2Int(Floor(p.x / Cell), Floor(p.y / Cell)), out var list)) return false;
            foreach (int id in list)
            {
                int o = id * Stride;
                if (Pieces[o + 8] != Bridge && Shapes.Distance(Shapes.Nearest(p, new Vector2(Pieces[o], Pieces[o + 1]), new Vector2(Pieces[o + 2], Pieces[o + 3])), p) < Pieces[o + 6] + beside) return true;
            }
            return false;
        }

        /// What the road or path is made of that is drawn on top there, or null. from: the height of who asks.
        public string RoadAt(Vector2 here, double from)
        {
            string o = null; double top = double.NegativeInfinity; var seg = Pieces;
            if (!grid.TryGetValue(new Vector2Int(Floor(here.x / Cell), Floor(here.y / Cell)), out var list)) return null;
            foreach (int id in list)
            {
                int k = id * Stride; Vector2 a = new Vector2(seg[k], seg[k + 1]), b = new Vector2(seg[k + 2], seg[k + 3]), on = Shapes.Nearest(here, a, b); bool bridge = seg[k + 8] == Bridge;
                double half = bridge ? Math.Max(seg[k + 6], Math.Max(seg[k + 9], seg[k + 10])) : seg[k + 6], d = Shapes.Distance(on, here), z = seg[k + 7];
                if (bridge) { if (from < Shapes.Lerp(seg[k + 4], seg[k + 5], Shapes.Distance(a, on) / Math.Max(Shapes.Distance(a, b), 0.01)) - 0.4) continue; z += 100; }      // over everything on the ground
                if (d <= half && z > top) { top = z; o = Ways[id]; }
                else if (d <= half + ShoulderWidth && seg[k + 8] == Shoulder && top < 0) { top = 0; o = "gravel"; }
            }
            return o;
        }

        /// The water at (u, v) of the tile, if there is some.
        public bool WaterAt(double u, double v, out Wet wet)
        {
            var p = new Vector2((float)u, (float)v); var key = new Vector2Int(Floor(p.x / WaterCell), Floor(p.y / WaterCell));
            foreach (var b in waters)
            {
                if (!b.Box.Has(p) || !b.Cells.TryGetValue(key, out var list)) continue;
                foreach (int q in list)
                {
                    int i = b.Water.Triangles[q], j = b.Water.Triangles[q + 1], k = b.Water.Triangles[q + 2];
                    Vector2 a = Corner(b.Water, i), ab = Corner(b.Water, j) - a, ac = Corner(b.Water, k) - a;
                    if (!Shapes.Inside(p, a, a + ab, a + ac)) continue;
                    // In between its corners, as it is drawn.
                    double whole = Shapes.Cross(ab, ac); bool flat = !(Math.Abs(whole) > 1e-6);
                    double fb = flat ? 0 : Shapes.Cross(p - a, ac) / whole, fc = flat ? 0 : Shapes.Cross(ab, p - a) / whole; var c = b.Water.Corners;
                    float Mix(int e) => (float)(c[i * 5 + e] * (1 - fb - fc) + c[j * 5 + e] * fb + c[k * 5 + e] * fc);
                    wet = new Wet { Level = Mix(2), Current = new Vector2(Mix(3), Mix(4)), Kind = b.Water.Kind };
                    return true;
                }
            }
            wet = default;
            return false;
        }
    }
}
