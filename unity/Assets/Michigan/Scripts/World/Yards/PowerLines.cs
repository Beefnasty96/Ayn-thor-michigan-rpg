using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Gutters along the eaves of every house, and downspouts from them to the ground at the corners (gutters.gd).
    public sealed class Gutters
    {
        const double Garages = 0.4;               // share of the garages that have them too
        const double AtCorner = 0.13, Off = 0.035; // from the end of a wall to the middle of a downspout, and from the wall
        const double Wide = 0.12, Hung = 0.035;   // Hung: a gutter on the wall itself is this far off it

        readonly KitParts parts; readonly TileData t; readonly BuildingGrid others; int self; Vector2[] ring; List<Door> doors; YardDeck deck; List<FrontSteps> steps; Color tint;

        Gutters(KitParts p, TileData tile, BuildingGrid grid) { parts = p; t = tile; others = grid; }

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b, 1);

        public static void Add(KitParts parts, TileData t, TileMap map, BuildingPlan[] plans, Facade[] looks, BuildingGrid others, List<YardDeck> decks, List<FrontSteps> stoops)
        {
            var deckOf = new Dictionary<int, YardDeck>(); var o = new Gutters(parts, t, others); var stepsOf = stoops.ToLookup(s => s.Building);
            foreach (var d in decks) deckOf[d.Building] = d;
            for (int bi = 0; bi < map.Buildings.Count; bi++)
            {
                var look = looks[bi]; var b = map.Buildings[bi];
                if (look == null) continue;
                long rnd = Kit.Hash(t, b.Ring[0], 31); int r = (int)(rnd % 100);
                if (!(look.Kind == "house" || look.Kind == "apartment" && b.Pitched || look.Kind == "garage" && b.Pitched && Kit.Share(rnd, 0) < Garages)) continue;
                o.tint = r < 62 ? C(0.86, 0.86, 0.84) : r < 76 ? C(0.30, 0.22, 0.17) : r < 87 ? C(0.70, 0.64, 0.54) : r < 94 ? C(0.10, 0.10, 0.11) : C(0.42, 0.43, 0.44);
                o.self = bi; o.ring = b.Ring; o.doors = plans[bi]?.Doors() ?? new List<Door>(); o.steps = stepsOf[bi].ToList(); deckOf.TryGetValue(bi, out o.deck);
                if (b.Pitched) o.PitchedRoof(b, rnd); else o.Flat(b);
            }
        }

        /// Along both eaves of a pitched roof.
        void PitchedRoof(Building b, long rnd)
        {
            var c = new Vector2[4];
            for (int k = 0; k < 4; k++) c[k] = new Vector2((float)b.Gable[k * 2], (float)b.Gable[k * 2 + 1]);
            if (Shapes.Distance(c[0], c[1]) < Shapes.Distance(c[1], c[2])) c = new[] { c[1], c[2], c[3], c[0] };
            Vector2 mid = (c[0] + c[1] + c[2] + c[3]) * 0.25f, across = Shapes.Unit(c[2] - c[1]); double half = Shapes.Distance(c[1], c[2]) * 0.5, length = Shapes.Distance(c[0], c[1]) * 0.5;
            double pitch = (b.Top - b.Eaves) / Math.Max(half, 0.1), beyond = Math.Min(0.32, 0.35 / Math.Max(pitch, 0.01)), y = b.Eaves - pitch * beyond;      // as BuildingMesh
            foreach (float s in new[] { 1f, -1f })
            {
                Vector2 away = across * s, e = new Vector2(-away.y, away.x), wall = mid + away * (float)half; var free = FreeWall(wall - e * (float)length, wall + e * (float)length, away);
                foreach (var (from, to) in free)
                {
                    double x0 = from - length - (from < 0.01 ? 0.32 : 0), x1 = to - length + (to > 2 * length - 0.01 ? 0.32 : 0); var edge = wall + away * (float)beyond;
                    parts.Put(Kit.Gutter, KitParts.V3(edge + e * (float)x0, y - Kit.Up), KitParts.V3(edge + e * (float)x1, y - Kit.Up), 1, KitParts.V3(away, 0), tint);
                }
                if (free.Count == 0) continue;
                // Where the walls stand under this eave: from, to, how far back.
                (double x, double back) lo = (double.PositiveInfinity, 0), up = (double.NegativeInfinity, 0);
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 p = ring[q] - wall, r = ring[(q + 1) % ring.Length] - wall;
                    if (!(Math.Abs(Shapes.Dot(Shapes.Unit(r - p), e)) > 0.97 && Shapes.Dot(p, away) > -0.6 && Shapes.Dot(r, away) > -0.6 && Shapes.Distance(p, r) > 0.5)) continue;
                    double a = Shapes.Dot(p, e), z = Shapes.Dot(r, e), back = Shapes.Dot(p + r, away) * 0.5;
                    if (Math.Min(a, z) < lo.x) lo = (Math.Min(a, z), back);
                    if (Math.Max(a, z) > up.x) up = (Math.Max(a, z), back);
                }
                if (double.IsInfinity(lo.x)) { lo = (-length, 0); up = (length, 0); }
                var ends = new List<(double x, double back)> { (lo.x + AtCorner, lo.back), (up.x - AtCorner, up.back) };
                if (length < 4.5) ends.RemoveAt((rnd >> 3 & 1) == 0 ? 1 : 0);
                foreach (var (x, back) in ends)
                    if (free.Exists(f => x + length > f.Item1 - 0.2 && x + length < f.Item2 + 0.2)) Down(wall + e * (float)x + away * (float)back, away, beyond - back, y - 0.10);
            }
        }

        /// Where nothing is built against a wall from a to b, in metres from a.
        List<(double, double)> FreeWall(Vector2 a, Vector2 b, Vector2 away)
        {
            double length = Shapes.Distance(a, b); int n = Math.Max(3, (int)Math.Ceiling(length)); var o = new List<(double, double)>();
            for (int k = 0; k < n; k++)
            {
                if (others.InsideOther(Shapes.Lerp(a, b, (k + 0.5) / n) + away * 0.35f, self)) continue;
                double from = length * k / n, to = length * (k + 1) / n;
                if (o.Count > 0 && Math.Abs(o[o.Count - 1].Item2 - from) < 0.001) o[o.Count - 1] = (o[o.Count - 1].Item1, to); else o.Add((from, to));
            }
            return o;
        }

        /// A pipe down the wall at p, from a gutter that hangs `far` before it.
        void Down(Vector2 p, Vector2 away, double far, double top)
        {
            foreach (var d in doors) if (Shapes.Distance(d.C, p) < d.Wide * 0.5 + 0.2) return;
            Vector2 foot = p + away * (float)Off, before = p + away * 0.1f; double low = t.HeightAt(foot.x, foot.y) + 0.10, bend = top; var side = KitParts.V3(away, 0);
            if (deck != null && Shapes.Inside(before, deck.Area)) low = Math.Max(low, deck.Z + 0.10);
            foreach (var s in steps) if (Shapes.Inside(before, s.Area)) low = Math.Max(low, s.Z + 0.10);
            if (far > 0.03)
            {
                // From the gutter back to the wall.
                bend = top - Math.Max(far * 0.8, 0.12);
                Vector3 from = KitParts.V3(p + away * (float)(far + 0.045), top), to = KitParts.V3(foot, bend), tip = KitParts.Unit(from - to);
                parts.Stand(Kit.Spout, to, KitParts.Length(from - to), KitParts.Unit(side - tip * KitParts.Dot(side, tip)), tint, tip);
            }
            if (bend - low < 0.4) return;
            parts.Stand(Kit.Spout, KitParts.V3(foot, low), bend - low + 0.02, side, tint);
            var o = KitParts.Unit(side * 0.95f - Vector3.up * 0.25f);                            // away from the wall at the bottom
            parts.Stand(Kit.Spout, KitParts.V3(foot, low + 0.02), 0.26, KitParts.Unit(Vector3.up - o * o.y), tint, o);
        }

        /// Round a house with a flat roof.
        void Flat(Building b)
        {
            int n = ring.Length;
            if (n < 3) return;
            float turn = Math.Sign(Shapes.Area(ring)); double y = b.Top - 0.03; var spouts = new List<Vector2>();
            for (int q = 0; q < n; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % n]; double length = Shapes.Distance(p0, p1);
                if (length < 0.25) continue;
                Vector2 e = (p1 - p0) / (float)length, away = new Vector2(e.y, -e.x) * turn, before = Shapes.Unit(p0 - ring[(q + n - 1) % n]), after = Shapes.Unit(ring[(q + 2) % n] - p1); var free = FreeWall(p0, p1, away);
                foreach (var (from, to) in free)
                {
                    // Round the outer corners, and only up to the other gutter in the inner ones.
                    double x0 = from, x1 = to;
                    if (x0 < 0.01) x0 -= Wide * Shapes.Clamp((double)Shapes.Cross(before, e) * turn, -1, 1);
                    if (x1 > length - 0.01) x1 += Wide * Shapes.Clamp((double)Shapes.Cross(e, after) * turn, -1, 1);
                    if (x1 - x0 <= 0.2) continue;
                    var a = KitParts.V3(p0 + e * (float)x0 + away * (float)Hung, y - Kit.Up);
                    parts.Put(Kit.Gutter, a, a + KitParts.V3(e, 0) * (float)(x1 - x0), 1, KitParts.V3(away, 0), tint);
                }
                if (length < 2 || free.Count == 0) continue;
                foreach (double x in new[] { AtCorner, length - AtCorner })
                {
                    var p = p0 + e * (float)x;
                    if (!(x > free[0].Item1 && x < free[free.Count - 1].Item2) || spouts.Exists(o => Shapes.Distance(o, p) < 6.5)) continue;
                    spouts.Add(p); Down(p, away, 0, y - 0.09);
                }
            }
        }
    }

    /// Ribbons that turn to the eye (Wire.shader): Normal goes along the wire, UV = (side: -1 or 1, radius).
    public sealed class Wires
    {
        public readonly List<Vector3> At = new List<Vector3>(), Along = new List<Vector3>(); public readonly List<Vector2> UV = new List<Vector2>(); public readonly List<int> Triangles = new List<int>();

        /// A wire that hangs `sag` metres down in its middle.
        public void Hang(Vector3 a, Vector3 b, double sag, double r)
        {
            int steps = Math.Min(Math.Max((int)Math.Ceiling(KitParts.Length(a - b) / 5.0), 3), 9), from = At.Count;
            for (int k = 0; k <= steps; k++)
            {
                double f = (double)k / steps; Vector3 p = KitParts.Lerp(a, b, f) - Vector3.up * (float)sag * 4f * (float)f * (float)(1 - f), d = KitParts.Unit(b - a - Vector3.up * (float)sag * 4f * (float)(1 - 2 * f));
                for (int s = -1; s <= 1; s += 2) { At.Add(p); Along.Add(d); UV.Add(new Vector2(s, (float)r)); }
            }
            for (int k = 0; k < steps; k++) { int i = from + k * 2; Triangles.Add(i); Triangles.Add(i + 1); Triangles.Add(i + 3); Triangles.Add(i); Triangles.Add(i + 3); Triangles.Add(i + 2); }
        }
    }

    /// Power lines along the streets of many neighbourhoods and of country roads: wooden poles on one side, wires that sag between
    /// them, transformers, and a line from the nearest pole to every house (power_lines.gd). Which streets have them comes from the
    /// place alone, and a line always has a pole where its street leaves the tile, so the lines of two tiles meet. Safe on worker threads.
    public sealed class PowerLines
    {
        public const float View = 420 + 180;      // of the wires
        const double Neighborhood = 560, Part = 0.72; // metres; share of the neighbourhoods, and of the stretches of country road
        const double Downtown = 0.5;              // where big buildings cover this much of what houses cover, the wires are under the ground
        const double Block = 125, Span = 38, High = 10.4, Drop = 7.3, Neutral = 8.3, Phone = 6.3, Reach = 36, Tile = 1000;   // High: of a pole. Drop: where the lines to the houses leave

        static readonly HashSet<string> busy = new HashSet<string> { "primary", "secondary", "tertiary" }, quiet = new HashSet<string> { "residential", "unclassified" };

        /// Fixed: at the edge of the tile, and in the next one too. Foot: height of the ground, where that isn't Z. Away: it stands in the next tile, only wires go there.
        public sealed class Pole { public Vector2 At, P, D, Over; public double Z, Foot = double.NaN; public bool Arm, Can, Fixed, Away; }
        sealed class Chain { public List<Vector2> Points = new List<Vector2>(); public List<float> Half = new List<float>(); public List<bool> Busy = new List<bool>(); }
        struct Bend { public Vector2 At, D; public double Half, S; public bool Edge, Busy; }

        public readonly List<Pole> Poles = new List<Pole>(); public readonly List<(int a, int b)> Spans = new List<(int, int)>();
        public readonly Dictionary<Vector2Int, Wires> All = new Dictionary<Vector2Int, Wires>();   // by piece of the tile

        readonly TileData t; readonly BuildingGrid houses; readonly StreetEdges edges; readonly Dictionary<Vector2Int, List<(int street, int point)>> near;
        readonly float[] small = new float[64], big = new float[64];                                // m2 of houses per block, and of tall buildings that aren't houses
        readonly Dictionary<Vector2Int, List<Vector2>> signs = new Dictionary<Vector2Int, List<Vector2>>();

        static Vector2Int CellOf(Vector2 p, float size) => new Vector2Int((int)Math.Floor(p.x / size), (int)Math.Floor(p.y / size));
        static void Put<T>(Dictionary<Vector2Int, List<T>> d, Vector2Int k, T x) { if (!d.TryGetValue(k, out var l)) d[k] = l = new List<T>(); l.Add(x); }
        static int BlockOf(Vector2 p) { var c = CellOf(p, (float)Block); return Math.Min(Math.Max(c.y, 0), 7) * 8 + Math.Min(Math.Max(c.x, 0), 7); }

        /// signs: where the poles of street signs and traffic lights stand (StreetData.Poles).
        public static PowerLines Plan(TileData t, TileMap map, BuildingGrid grid, StreetEdges edges, List<Vector2> signs)
        {
            var o = new PowerLines(t, map, grid, edges, signs);
            if (t.OpenWater) return o;
            foreach (var chain in Chains(edges.Lines.FindAll(l => l.Own != null && !l.Bridge && !l.Link && (busy.Contains(l.Class) || quiet.Contains(l.Class))))) o.Along(chain);
            return o;
        }

        PowerLines(TileData tile, TileMap map, BuildingGrid grid, StreetEdges e, List<Vector2> poles)
        {
            t = tile; houses = grid; edges = e; near = StreetEdges.SegmentGrid(e.Lines);
            foreach (var b in map.Buildings)
            {
                int c = BlockOf(b.Outline[0]); double area = Math.Abs(b.OutlineArea);
                if (area < 420) small[c] = (float)(small[c] + area); else if (b.Top - b.Base > 7.5) big[c] = (float)(big[c] + area);
            }
            foreach (var p in poles) Put(signs, CellOf(p, 4), p);
        }

        /// Is p clear of buildings, streets, paths and signs?
        bool Clear(Vector2 p)
        {
            if (houses.Covers(p, 0.9f)) return false;
            var home = CellOf(p, 16);
            for (int y = -1; y <= 1; y++)
            for (int x = -1; x <= 1; x++)
                if (near.TryGetValue(home + new Vector2Int(x, y), out var list))
                    foreach (var (s, q) in list) { var l = edges.Lines[s]; if (Shapes.Distance(Shapes.Nearest(p, l.Points[q], l.Points[q + 1]), p) < l.Half + (l.Street ? 0.45 : 0.25)) return false; }
            foreach (var b in edges.Bays) if (b.Box.Grow(0.5).Has(p) && Shapes.Inside(p, b.Ring)) return false;
            home = CellOf(p, 4);
            for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) if (signs.TryGetValue(home + new Vector2Int(x, y), out var l)) foreach (var s in l) if (Shapes.Distance(s, p) < 1.3) return false;
            return true;
        }

        /// Which way a street leaves from one of its ends.
        static Vector2 Leaves(Vector2[] p, int end) { int n = p.Length; return end == 0 ? Shapes.Unit(p[Math.Min(2, n - 1)] - p[0]) : Shapes.Unit(p[Math.Max(n - 3, 0)] - p[n - 1]); }

        /// Streets joined up at their ends where they go straight on.
        static List<Chain> Chains(List<StreetEdges.StreetLine> streets)
        {
            var ends = new Dictionary<Vector2Int, List<(int street, int end)>>(); var order = new List<Vector2Int>();
            for (int n = 0; n < streets.Count; n++)
                for (int e = 0; e < 2; e++)
                {
                    var p = streets[n].Raw[e == 0 ? 0 : streets[n].Raw.Length - 1] * 4f; var key = new Vector2Int(Shapes.Round(p.x), Shapes.Round(p.y));
                    if (!ends.ContainsKey(key)) order.Add(key);
                    Put(ends, key, (n, e));
                }
            var next = new Dictionary<(int street, int end), (int street, int end)>();
            foreach (var key in order)
            {
                var pairs = new List<(double straight, (int, int) a, (int, int) b)>(); var list = ends[key];
                for (int a = 0; a < list.Count; a++)
                for (int b = a + 1; b < list.Count; b++)
                {
                    StreetEdges.StreetLine p = streets[list[a].street], q = streets[list[b].street];
                    if (p == q) continue;
                    double straight = -Shapes.Dot(Leaves(p.Raw, list[a].end), Leaves(q.Raw, list[b].end));
                    if (straight > 0.8) pairs.Add((straight + (p.Class == q.Class ? 0.2 : 0), list[a], list[b]));
                }
                foreach (var (_, a, b) in pairs.OrderByDescending(p => p.straight)) if (!next.ContainsKey(a) && !next.ContainsKey(b)) { next[a] = b; next[b] = a; }
            }
            var used = new HashSet<int>(); var o = new List<Chain>();
            for (int n = 0; n < streets.Count; n++)
            {
                if (used.Contains(n)) continue;
                // Back to where it begins, then along it.
                (int street, int end) at = (n, 0); var seen = new HashSet<int> { n };
                while (next.TryGetValue(at, out var on) && !seen.Contains(on.street)) { at = (on.street, 1 - on.end); seen.Add(at.street); }
                var c = new Chain();
                while (used.Add(at.street))
                {
                    var l = streets[at.street];
                    for (int k = 0; k < l.Raw.Length; k++)
                    {
                        var p = l.Raw[at.end == 1 ? l.Raw.Length - 1 - k : k];
                        if (c.Points.Count > 0 && Shapes.Distance(c.Points[c.Points.Count - 1], p) <= 0.05) continue;
                        c.Points.Add(p); c.Half.Add((float)l.Half); c.Busy.Add(busy.Contains(l.Class));
                    }
                    if (!next.TryGetValue((at.street, 1 - at.end), out at)) break;
                }
                if (c.Points.Count > 1) o.Add(c);
            }
            return o;
        }

        /// Has this place power lines, for streets that run mostly east and west (or not)?
        bool Has(Vector2 p, bool east, bool main)
        {
            Vector2 w = new Vector2((float)(t.Key.x * Tile + p.x), (float)((t.Key.y + 1) * Tile - p.y)); long rnd = Hashes.Of((int)Math.Floor(w.x / Neighborhood), (int)Math.Floor(w.y / Neighborhood), 91);
            if (Kit.Share(rnd, 0) > Part) return false;
            // In a grid of streets the lines run along those of one direction, and along the busy ones.
            return main || edges.Town.At(p) < 0.9 || east == ((rnd & 1) == 0);
        }

        void Along(Chain c)
        {
            // The parts inside the tile, from edge to edge.
            var part = new List<Bend>(); double s = 0;
            void End() { if (part.Count > 0) Stretch(part, s); part = new List<Bend>(); s = 0; }
            for (int q = 0; q + 1 < c.Points.Count; q++)
            {
                Vector2 a = c.Points[q], b = c.Points[q + 1], d = Shapes.Unit(b - a); double f0 = 0, f1 = 1;
                for (int axis = 0; axis < 2; axis++)
                {
                    double v = (double)b[axis] - a[axis];
                    if (Math.Abs(v) < 0.0001) { if (a[axis] < 0 || a[axis] > Tile) f1 = -1; continue; }
                    double x0 = -a[axis] / v, x1 = (Tile - a[axis]) / v;
                    f0 = Math.Max(f0, Math.Min(x0, x1)); f1 = Math.Min(f1, Math.Max(x0, x1));
                }
                if (f1 <= f0) { End(); continue; }
                if (part.Count == 0) part.Add(new Bend { At = Shapes.Lerp(a, b, f0), D = d, Half = c.Half[q], S = 0, Edge = f0 > 0, Busy = c.Busy[q] });
                s += Shapes.Distance(a, b) * (f1 - f0);
                part.Add(new Bend { At = Shapes.Lerp(a, b, f1), D = d, Half = c.Half[q], S = s, Edge = f1 < 1, Busy = c.Busy[q] });
                if (f1 < 1) End();
            }
            End();
        }

        static readonly double[] moves = { 0, 2.5, -2.5, 5, -5, 8, -8, 11, -11, 14 }, stay = { 0 }, atCurb = { 1.25, 0.95, 3.9 }, atRoad = { 2.6, 3.8 };   // between the curb and the sidewalk, or behind that

        /// Poles along a stretch of street.
        void Stretch(List<Bend> part, double length)
        {
            Bend first = part[0], end = part[part.Count - 1];
            if (length < (first.Edge || end.Edge ? 6 : 24)) return;
            int n = Math.Max(1, Shapes.Round(length / Span)), last = -1;
            for (int k = 0; k <= n; k++)
            {
                double want = length * k / n;
                // On the same side whichever way the street was drawn. Where it leaves the tile, both tiles have to see it the same
                // way, so a line may cross the street halfway between two edges.
                var by = first.Edge && (k * 2 <= n || !end.Edge) ? first : end; var way = by.Edge ? by.D : end.At - first.At; bool east = Math.Abs(way.x) > Math.Abs(way.y);
                float side = (east ? way.x : way.y) < 0 ? -1 : 1; bool isFixed = k == 0 && first.Edge || k == n && end.Edge; Pole at = null;
                foreach (double move in isFixed ? stay : moves)
                {
                    double x = want + move; int q = 1;
                    if (x < 0 || x > length) continue;
                    while (q < part.Count - 1 && part[q].S < x) q++;
                    Bend from = part[q - 1], to = part[q]; Vector2 p = Shapes.Lerp(from.At, to.At, Shapes.Clamp((x - from.S) / Math.Max(to.S - from.S, 0.001), 0, 1)), over = new Vector2(-to.D.y, to.D.x) * side;
                    foreach (double off in edges.Town.At(p) >= StreetEdges.Curbs ? atCurb : atRoad)
                    {
                        var foot = p + over * (float)(to.Half + off);
                        if (isFixed || Clear(foot) && Box.Tile.Has(foot)) { at = new Pole { At = foot, P = p, D = to.D, Over = over }; break; }
                    }
                    if (at != null) break;
                }
                if (at == null) continue;                            // the next one is farther away then
                int block = BlockOf(at.P);
                if (!isFixed && big[block] > 2000 && big[block] > small[block] * Downtown || !Has(at.P, east, by.Busy)) { last = -1; continue; }
                at.Z = t.HeightAt(Shapes.Clamp(at.At.x, 0, Tile), Shapes.Clamp(at.At.y, 0, Tile)); at.Arm = by.Busy; at.Can = !isFixed && Kit.Hash(t, at.At, 7) % 3 == 0; at.Fixed = isFixed;
                Poles.Add(at); int id = Poles.Count - 1;
                if (last >= 0) { double span = Shapes.Distance(Poles[last].At, at.At); if (span < 85 && span > 3) Spans.Add((last, id)); }
                last = id;
            }
        }

        /// Takes poles out. The wires go on to the next ones, if these are near enough.
        public void Remove(HashSet<int> gone)
        {
            var next = new int[Poles.Count]; for (int k = 0; k < next.Length; k++) next[k] = -1;
            foreach (var (a, b) in Spans) next[a] = b;
            var id = new int[Poles.Count]; var left = new List<Pole>(); var spans = new List<(int a, int b)>();
            for (int k = 0; k < id.Length; k++) if (gone.Contains(k)) id[k] = -1; else { id[k] = left.Count; left.Add(Poles[k]); }
            for (int k = 0; k < id.Length; k++)
            {
                if (id[k] < 0) continue;
                int b = next[k]; while (b >= 0 && id[b] < 0) b = next[b];
                if (b >= 0 && Shapes.Distance(Poles[k].At, Poles[b].At) < 85) spans.Add((id[k], id[b]));
            }
            Poles.Clear(); Poles.AddRange(left); Spans.Clear(); Spans.AddRange(spans);
        }

        // ------------------------------------------------------------ what one sees

        Wires At(Vector2 p)
        {
            var c = CellOf(p, (float)(Tile / Kit.Pieces)); var key = new Vector2Int(Math.Min(Math.Max(c.x, 0), Kit.Pieces - 1), Math.Min(Math.Max(c.y, 0), Kit.Pieces - 1));
            if (!All.TryGetValue(key, out var w)) All[key] = w = new Wires();
            return w;
        }

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b, 1);
        static readonly Color[] browns = { C(0.42, 0.34, 0.27), C(0.50, 0.44, 0.37), C(0.36, 0.29, 0.23) }; static readonly Color steel = C(0.62, 0.64, 0.65), knob = C(0.45, 0.47, 0.50), gray = C(0.58, 0.60, 0.61);

        static Vector3 Over(Pole p) => new Vector3(p.Over.x, 0, p.Over.y);
        /// Crossarms are bolted to one face of the pole.
        static Vector3 Arm(Pole p) => new Vector3(p.D.x, 0, p.D.y) * 0.165f;
        /// On the street's side of a pole.
        static Vector3 Beside(Pole p, double h) => new Vector3(p.At.x, (float)(p.Z + h), p.At.y) - Over(p) * 0.14f;
        static Vector3 Up(double h) => Vector3.up * (float)h;

        /// Poles and what hangs on them go into `parts`, the wires into All. fences: trees keep out of the wires.
        public void Build(KitParts parts, HashSet<Vector2Int> fences, TileMap map, Facade[] looks, BuildingPlan[] plans)
        {
            foreach (var p in Poles)
            {
                if (p.Away) continue;
                double deep = double.IsNaN(p.Foot) ? 0 : p.Z - p.Foot;
                long rnd = Kit.Hash(t, p.At, 3); var brown = browns[rnd % 3]; Vector3 over = Over(p), foot = new Vector3(p.At.x, (float)p.Z, p.At.y);
                parts.Stand(Kit.Pole, foot - Up(0.3 + deep), High + 0.3 + deep, KitParts.Turned(over, rnd % 60 * 0.1), brown);
                for (int q = 0; q < 4; q++) parts.Upright(foot + KitParts.Turned(new Vector3(0.13f, 0, 0), Math.PI * 2 * q / 4), foot + KitParts.Turned(new Vector3(0.13f, 0, 0), Math.PI * 2 * (q + 1) / 4), -0.3 - deep, 6);
                if (p.Arm)
                {
                    parts.Put(Kit.Arm, foot + over * 1.15f + Up(High - 0.45 - Kit.Up), foot - over * 1.15f + Up(High - 0.45 - Kit.Up), 1, new Vector3(p.D.x, 0, p.D.y), brown);
                    foreach (float x in new[] { -1.05f, 1.05f }) parts.Stand(Kit.Knob, foot + over * x + Arm(p) + Up(High - 0.40 - Kit.Up), 1, over, knob);
                }
                parts.Stand(Kit.Knob, foot + Up(High - 0.02 - Kit.Up), 1, over, knob);
                if (p.Can)
                {
                    parts.Stand(Kit.Can, foot + Up(Neutral + 0.25 - Kit.Up), 1, over, steel);
                    At(p.At).Hang(foot + over * 0.42f + Up(Neutral + 1.3), foot + Up(High + 0.12), 0, 0.006);
                }
                fences.Add(Kit.Cell(p.At));
            }
            foreach (var (n, m) in Spans)
            {
                Pole a = Poles[n], b = Poles[m]; Vector3 from = new Vector3(a.At.x, (float)a.Z, a.At.y), to = new Vector3(b.At.x, (float)b.Z, b.At.y); double length = KitParts.Length(from - to), sag = length * length * 0.00045;
                var w = At((a.At + b.At) * 0.5f);
                w.Hang(from + Up(High + 0.13), to + Up(High + 0.13), sag, 0.007);
                if (a.Arm && b.Arm) foreach (float x in new[] { -1.05f, 1.05f }) w.Hang(from + Over(a) * x + Arm(a) + Up(High - 0.25), to + Over(b) * x + Arm(b) + Up(High - 0.25), sag, 0.007);
                w.Hang(Beside(a, Neutral), Beside(b, Neutral), sag * 1.15, 0.010); w.Hang(Beside(a, Phone), Beside(b, Phone), sag * 1.3, 0.020);
                for (int e = 0, k = (int)Math.Ceiling(length / 1.2); e < k; e++) fences.Add(Kit.Cell(Shapes.Lerp(a.At, b.At, Math.Min(e * 1.2 / length, 1))));
            }
            ToHouses(parts, map, looks, plans);
        }

        /// A line from the nearest pole to every house, to a pipe at one of its corners that goes down to the meter.
        void ToHouses(KitParts parts, TileMap map, Facade[] looks, BuildingPlan[] plans)
        {
            var at = new Dictionary<Vector2Int, List<Pole>>();
            foreach (var p in Poles) Put(at, CellOf(p.At, (float)Reach), p);
            if (at.Count == 0) return;
            for (int bi = 0; bi < looks.Length; bi++)
            {
                var look = looks[bi];
                if (look == null || look.Kind != "house") continue;
                var ring = map.Buildings[bi].Ring; var home = CellOf(ring[0], (float)Reach); var close = new List<Pole>();
                for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) if (at.TryGetValue(home + new Vector2Int(x, y), out var l)) close.AddRange(l);
                if (close.Count == 0) continue;
                float turn = Math.Sign(Shapes.Area(ring)); var doors = plans[bi]?.Doors() ?? new List<Door>(); Pole best = null; double least = Reach; Vector2 corner = default, away = default;
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double length = Shapes.Distance(p0, p1);
                    if (length < 2) continue;
                    Vector2 e = (p1 - p0) / (float)length, o = new Vector2(e.y, -e.x) * turn;
                    foreach (double x in new[] { 0.33, length - 0.33 })
                    {
                        var c = p0 + e * (float)x;
                        foreach (var pole in close)
                        {
                            var to = pole.At - c; double d = Shapes.Length(to);
                            if (d < least && Shapes.Dot(to, o) > d * 0.25 && !doors.Exists(k => Shapes.Distance(k.C, c) < 1)) { least = d; best = pole; corner = c; away = o; }
                        }
                    }
                }
                double top = look.Floor + look.Top + 0.85;
                if (best == null || top > best.Z + Drop + 1.5) continue;
                var p = corner + away * 0.045f; Vector3 a = Beside(best, Math.Min(Drop, Neutral - 0.2)), b = new Vector3(p.x, (float)(top - 0.08), p.y); bool free = true;
                for (int k = 1; k < 9 && free; k++) { double f = k / 9.0; free = houses.NeighbourTop(Shapes.Lerp(new Vector2(a.x, a.z), p, f), bi) <= Shapes.Lerp(a.y, b.y, f) - 1.6; }
                if (!free) continue;
                var side = new Vector3(away.x, 0, away.y); double low = Math.Max(Math.Min(look.Floor + 1.5, top - 1.6), t.HeightAt(p.x, p.y) + 1.1);
                if (top - low < 1.2) continue;
                parts.Stand(Kit.Mast, new Vector3(p.x, (float)low, p.y), top - low, side, gray);
                parts.Stand(Kit.Meter, new Vector3(corner.x, (float)(low - 0.3 - Kit.Up), corner.y), 1, side, gray);
                At((best.At + p) * 0.5f).Hang(a, b, least * least * 0.0008 + 0.1, 0.011);
            }
        }
    }
}
