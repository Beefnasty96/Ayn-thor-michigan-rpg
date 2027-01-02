using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Bridges and the ground they start from, made to fit when a tile is built (bridge_ends.gd; the reasons are there):
    ///   * a deck starts as high as the road comes in, and the road runs onto it in one smooth curve,
    ///   * the ground under the last metres of the road is raised (or lowered) to that curve,
    ///   * the deck goes on a few metres over the ground (Road.Before, After), where the grid of the ground can't follow,
    ///   * sidewalks that the map has as bridges of their own beside a road bridge become part of its deck (Road.Left, Right).
    /// Changes the tile's roads and heights before anything is built. Both tiles at an edge come to the same heights.
    /// Then come the walkways for people and stairs (Boardwalks). Safe on worker threads.
    public static class BridgeEnds
    {
        const double Near = 18, Far = 45, AlongMost = 80, CurveLong = 20, Easy = 12, SlabLong = 11, Step = 2.8, Side = 8, Rise = 4, Reach = 9.5;
        public const double SidewalkWidth = 1.8;       // MapTileBuilder.SIDEWALK_W
        static readonly HashSet<string> foot = new HashSet<string> { "footway", "sidewalk", "crosswalk", "path", "cycleway", "steps", "bridleway", "pedestrian" };

        public static bool IsFoot(string cls) => foot.Contains(cls);

        internal enum Kind { Road, Walk, Rail }

        internal sealed class Way
        {
            public string Class; public double Half; public bool Bridge, Landmark, Sidewalks; public Kind Kind;
            public Vector2[] Points; public float[] Z; public Road Own, Source; public Box Box, Wide;
            public float[] Left, Right; public Way PartOf;
        }

        /// A stretch along a way and what goes on from it.
        sealed class Line
        {
            public List<Vector2> Points = new List<Vector2>(); public List<float> Z = new List<float>(), S = new List<float>();
            public bool Met; public double Cross = double.PositiveInfinity; public List<int> Ways = new List<int>();
            public float End => S[S.Count - 1];
        }

        /// Where a deck meets the ground.
        sealed class Joint
        {
            public Vector2 At, Into; public double Half, Corner, Up, Long, Z0, Z1, M0, M1, Room; public Line Deck, Road; public Way Way; public int End, Count;
            public double Left, Right; public List<Vector3> Slab, Alone;
        }

        public readonly struct Place { public readonly double D, F, S; public readonly int Q; public readonly Vector2 P; public Place(double d, int q, double f, Vector2 p, double s) { D = d; Q = q; F = f; P = p; S = s; } }

        /// `open`: paths get a way through below every bridge (Underpasses), which the Godot game does not do.
        /// `around`: the roads just outside of the tile (MapCatalog.Around); `houses`: the buildings there, asked for where stairs are put.
        public static void Prepare(TileData t, TileMap map, List<Road> around, Func<List<Neighbour>> houses = null, bool open = false)
        {
            if (t.OpenWater) return;
            var ways = Ways(map, around);
            if (ways == null) return;
            if (!ways.Any(w => w.Bridge)) { map.Walks = Boardwalks.Plan(t, map, ways, houses); return; }     // only stairs
            var at = new Dictionary<Vector2Int, List<(int way, int point)>>();
            for (int w = 0; w < ways.Count; w++)
                for (int q = 0; q < ways[w].Points.Length; q++)
                {
                    var key = Key(ways[w].Points[q]);
                    if (!at.TryGetValue(key, out var l)) at[key] = l = new List<(int, int)>();
                    l.Add((w, q));
                }
            JoinWalks(ways);
            var joints = Joints(ways, at);
            var up = new Dictionary<Vector2Int, double>();  // place -> how much higher the deck gets there
            foreach (var j in joints)
            {
                Aim(j);
                if (!(j.Up > 0)) continue;
                double length = j.Deck.Met ? j.Deck.End : AlongMost;
                for (int q = 0; q < j.Deck.S.Count; q++)
                {
                    var key = Key(j.Deck.Points[q]);
                    up.TryGetValue(key, out double had);
                    up[key] = had + j.Up * Math.Max(1 - j.Deck.S[q] / Math.Max(length, 1), 0);
                }
            }
            double Raised(Vector2 p) => up.TryGetValue(Key(p), out double u) ? u : 0;
            if (up.Count > 0)
                foreach (var w in ways)
                    if (w.Bridge) for (int q = 0; q < w.Z.Length; q++) w.Z[q] = (float)(w.Z[q] + Raised(w.Points[q]));
            foreach (var j in joints)
            {
                for (int q = 0; q < j.Deck.Z.Count; q++) j.Deck.Z[q] = (float)(j.Deck.Z[q] + Raised(j.Deck.Points[q]));
                Curve(j);
            }
            Shape(t, ways, joints);
            Slabs(t, map, joints);
            Write(map, ways, joints);
            map.Walks = Boardwalks.Plan(t, map, ways, houses);
            if (open) Underpasses.Open(t, map, ways, (k, q, step, far) => { var l = Walk(ways, at, k, q, step, far); return (l.Points, l.Z); });
        }

        internal static Vector2Int Key(Vector2 p) => new Vector2Int((int)Math.Floor((float)((float)(p.x * 5f) + 0.025f)), (int)Math.Floor((float)((float)(p.y * 5f) + 0.025f)));

        /// The roads, paths and railways in and around the tile, null if none of them is a bridge.
        static List<Way> Ways(TileMap map, List<Road> around)
        {
            var o = new List<Way>(); bool any = false;
            foreach (bool own in new[] { true, false })
                foreach (var r in own ? map.Roads : around)
                {
                    if (r.IsWater || r.Points.Length < 2) continue;
                    bool bridge = r.Bridge && !r.Name.Contains("Skywalk");
                    if (r.Bridge && !bridge) continue;
                    any |= bridge || own && r.Class == "steps";
                    o.Add(new Way
                    {
                        Class = r.Class, Half = r.Width * 0.5, Bridge = bridge, Kind = r.Class == "rail" ? Kind.Rail : foot.Contains(r.Class) ? Kind.Walk : Kind.Road,
                        Points = r.Points, Z = Array.ConvertAll(r.Z, z => (float)z), Own = own ? r : null, Source = r, Landmark = r.Landmark, Sidewalks = r.Sidewalks,
                        Box = Box.Of(r.Points).Grow(0.5)
                    });
                }
            return any ? o : null;
        }

        // ------------------------------------------------------------ sidewalks beside a bridge

        static void JoinWalks(List<Way> ways)
        {
            var roads = ways.Where(w => w.Bridge && w.Kind == Kind.Road).ToList();
            foreach (var b in roads)
            {
                double own = b.Sidewalks ? SidewalkWidth : 0.45;
                b.Left = new float[b.Points.Length]; b.Right = new float[b.Points.Length];
                for (int q = 0; q < b.Left.Length; q++) b.Left[q] = b.Right[q] = (float)(b.Half + own);
                b.Wide = Box.Of(b.Points).Grow(b.Half + Reach + 3);
            }
            foreach (var f in ways)
            {
                int n = f.Points.Length;
                if (!f.Bridge || f.Kind != Kind.Walk || f.Class == "steps" || f.Half > 3 || Shapes.Distance(f.Points[0], f.Points[n - 1]) < 8) continue;
                Way best = null; double most = n * 0.7;
                foreach (var b in roads)
                {
                    if (b.Landmark || !b.Wide.Meets(f.Box)) continue;
                    int beside = 0;
                    for (int q = 0; q < n; q++)
                    {
                        if (beside + n - q <= most) break;
                        var near = Nearest(b.Points, f.Points[q]);
                        double z = Shapes.Lerp(b.Z[near.Q], b.Z[near.Q + 1], near.F);
                        if (near.D > b.Half - 0.5 && near.D < b.Half + Reach && Math.Abs(z - f.Z[q]) < 3) beside++;
                    }
                    if (beside > most) { most = beside; best = b; }
                }
                if (best == null) continue;
                f.PartOf = best;
                int last = best.Points.Length - 1;
                for (int q = 0; q <= last; q++)
                {
                    var way = Shapes.Unit(best.Points[Math.Min(q + 1, last)] - best.Points[Math.Max(q - 1, 0)]);
                    var off = Nearest(f.Points, best.Points[q]).P - best.Points[q];
                    double right = Shapes.Dot(new Vector2(-way.y, way.x), off);
                    if (Math.Abs(Shapes.Dot(way, off)) < 14 && Math.Abs(right) > best.Half - 0.5 && Math.Abs(right) < best.Half + Reach)
                    {
                        var side = right > 0 ? best.Right : best.Left;
                        side[q] = (float)Math.Max(side[q], Math.Abs(right) + f.Half + 0.3);
                    }
                }
            }
        }

        /// The nearest place on a line: distance, piece, how far along that, where, metres from its start.
        public static Place Nearest(IReadOnlyList<Vector2> pts, Vector2 p)
        {
            var o = new Place(double.PositiveInfinity, 0, 0, pts[0], 0);
            double s = 0;
            for (int q = 0; q < pts.Count - 1; q++)
            {
                Vector2 ab = pts[q + 1] - pts[q];
                double l = Shapes.Length(ab), f = Shapes.Clamp(Shapes.Dot(p - pts[q], ab) / Math.Max(l * l, 1e-6), 0, 1);
                Vector2 c = pts[q] + ab * (float)f;
                double d = Shapes.Distance(p, c);
                if (d < o.D) o = new Place(d, q, f, c, s + l * f);
                s += l;
            }
            return o;
        }

        // ------------------------------------------------------------ where a deck meets the ground

        static List<Joint> Joints(List<Way> ways, Dictionary<Vector2Int, List<(int way, int point)>> at)
        {
            var found = new Dictionary<Vector2Int, List<Joint>>(); var order = new List<List<Joint>>();
            var here = Box.Tile.Grow(Far + 25);            // as far as a joint reaches
            for (int k = 0; k < ways.Count; k++)
            {
                var w = ways[k];
                if (!w.Bridge || w.Kind == Kind.Walk) continue;
                for (int end = 0; end < 2; end++)
                {
                    int q = end == 0 ? 0 : w.Points.Length - 1;
                    var key = Key(w.Points[q]);
                    var deck = Walk(ways, at, k, q, end == 0 ? 1 : -1, AlongMost);
                    if (deck.Points.Count < 2) continue;
                    var into = WayOut(deck.Points);
                    // (Decks of two streets can start at one place.)
                    found.TryGetValue(key, out var known);
                    var same = known?.Find(o => Shapes.Dot(into, o.Into) > 0.95);
                    if (same != null && same.Count >= w.Points.Length) continue;
                    // The road that goes straight on.
                    double best = 0.6, corner = 0;         // corner: half the width of another street that comes in right here
                    (int way, int point, int step) next = (-1, 0, 0);
                    foreach (var (e, point) in at[key])
                    {
                        var o = ways[e]; int last = o.Points.Length - 1;
                        if (o.Kind == Kind.Road && w.Kind == Kind.Road && e != k)
                        {
                            var along = Shapes.Unit(o.Points[Math.Min(point + 1, last)] - o.Points[Math.Max(point - 1, 0)]);
                            if (Math.Abs(Shapes.Cross(along, into)) > 0.6) corner = Math.Max(corner, o.Half);
                        }
                        if (o.Bridge || o.Kind != w.Kind) continue;
                        foreach (int step in new[] { 1, -1 })
                        {
                            int i = point;
                            while (i + step >= 0 && i + step <= last && Shapes.Distance(o.Points[i], w.Points[q]) < 1.5) i += step;
                            var way = o.Points[i] - w.Points[q];
                            double dot = Shapes.Dot(-Shapes.Unit(way), into);
                            if (Shapes.Length(way) > 0.3 && dot > best) { best = dot; next = (e, point, step); }
                        }
                    }
                    if (next.way < 0 || !here.Has(w.Points[q])) continue;
                    var road = Walk(ways, at, next.way, next.point, next.step, Far + 1);
                    if (road.Points.Count < 2 || road.End < 2) continue;
                    if (known == null) { found[key] = known = new List<Joint>(); order.Add(known); }
                    if (same != null) known.Remove(same);
                    known.Add(new Joint
                    {
                        At = w.Points[q], Half = w.Half, Deck = deck, Road = road, Into = into, Way = w, End = end, Corner = corner, Count = w.Points.Length,
                        Left = w.Left != null ? w.Left[q] : w.Half + 0.45, Right = w.Right != null ? w.Right[q] : w.Half + 0.45
                    });
                }
            }
            return order.SelectMany(l => l).ToList();
        }

        static Line Walk(List<Way> ways, Dictionary<Vector2Int, List<(int way, int point)>> at, int k, int q, int step, double far)
        {
            var w = ways[k];
            var o = new Line();
            o.Points.Add(w.Points[q]); o.Z.Add(w.Z[q]); o.S.Add(0); o.Ways.Add(k);
            while (o.End < far)
            {
                int n = q + step;
                if (n < 0 || n >= w.Points.Length)
                {
                    int cnt = o.Points.Count;
                    if (cnt < 2) break;
                    var way = Shapes.Unit(o.Points[cnt - 1] - o.Points[Math.Max(cnt - 3, 0)]);
                    double best = 0.6; (int way, int point, int step) next = (-1, 0, 0);
                    if (at.TryGetValue(Key(o.Points[cnt - 1]), out var list))
                        foreach (var (e, point) in list)
                        {
                            var other = ways[e];
                            if (other.Kind != w.Kind || o.Ways.Contains(e)) continue;
                            if (other.Bridge != w.Bridge) { o.Met = true; continue; }
                            foreach (int go in new[] { 1, -1 })
                            {
                                int i = point + go;
                                if (i < 0 || i >= other.Points.Length) continue;
                                double dot = Shapes.Dot(way, Shapes.Unit(other.Points[i] - other.Points[point]));
                                if (dot > best) { best = dot; next = (e, point, go); }
                            }
                        }
                    if (next.way < 0 || o.Met && w.Bridge) break;
                    o.Met = false;
                    (k, q, step) = next;
                    w = ways[k];
                    o.Ways.Add(k);
                    continue;
                }
                double length = Shapes.Distance(o.Points[o.Points.Count - 1], w.Points[n]);
                q = n;
                if (length < 0.02) { o.Z[o.Z.Count - 1] = w.Z[n]; continue; }
                o.S.Add((float)(o.End + length)); o.Points.Add(w.Points[n]); o.Z.Add(w.Z[n]);
            }
            if (!ways[o.Ways[0]].Bridge) o.Cross = Crossing(ways, o);
            return o;
        }

        /// Metres along a line on the ground to the edge of the first street or railway that crosses or joins it there.
        static double Crossing(List<Way> ways, Line l)
        {
            double o = double.PositiveInfinity;
            var box = Box.Of(l.Points);
            for (int k = 0; k < ways.Count; k++)
            {
                var w = ways[k];
                if (w.Bridge || w.Kind == Kind.Walk || l.Ways.Contains(k) || !w.Box.Touches(box)) continue;
                for (int i = 0; i < w.Points.Length - 1; i++)
                {
                    if (!new Box { At = w.Points[i] }.With(w.Points[i + 1]).Grow(0.5).Meets(box)) continue;
                    for (int q = 0; q < l.Points.Count - 1; q++)
                    {
                        Vector2 ab = l.Points[q + 1] - l.Points[q], cd = w.Points[i + 1] - w.Points[i];
                        if (Math.Abs(Shapes.Cross(Shapes.Unit(ab), Shapes.Unit(cd))) < 0.4) continue;
                        var (one, two) = Shapes.Nearest(l.Points[q], l.Points[q + 1], w.Points[i], w.Points[i + 1]);
                        if (!(Shapes.Distance(one, two) < 0.3)) continue;
                        double s = l.S[q] + (double)Shapes.Distance(l.Points[q], one);
                        if (s > 0.5 && Math.Abs((double)l.Z[q] - w.Z[i]) < 2) o = Math.Min(o, s - w.Half);   // (not one that it goes over)
                        break;
                    }
                }
            }
            return o;
        }

        static Vector2 WayOut(List<Vector2> pts)
        {
            foreach (var p in pts) if (Shapes.Distance(p, pts[0]) > 1.5) return Shapes.Unit(p - pts[0]);
            return Shapes.Unit(pts[pts.Count - 1] - pts[0]);
        }

        /// bsearch(): the first that isn't less.
        public static int Find(IReadOnlyList<float> a, double x)
        {
            float v = (float)x; int lo = 0, hi = a.Count;
            while (lo < hi) { int m = (lo + hi) / 2; if (a[m] < v) lo = m + 1; else hi = m; }
            return lo;
        }

        static (int q, double f) On(Line l, double s)
        {
            int q = Math.Min(Math.Max(Find(l.S, s) - 1, 0), l.S.Count - 2);
            return (q, Shapes.Clamp((s - l.S[q]) / Math.Max((double)l.S[q + 1] - l.S[q], 1e-4), 0, 1));
        }

        static double Height(Line l, double s) { var (q, f) = On(l, s); return Shapes.Lerp(l.Z[q], l.Z[q + 1], f); }
        static Vector2 At(Line l, double s) { var (q, f) = On(l, s); return Shapes.Lerp(l.Points[q], l.Points[q + 1], f); }

        /// How high the deck has to start: where the road would be without the dip.
        static void Aim(Joint j)
        {
            double room = j.Road.End, z0 = j.Deck.Z[0];
            if (j.Way.Landmark || room < 10) return;
            double near = room >= Near + 8 ? Near : room * 0.6, far = Math.Min(Far, room), za = Height(j.Road, near);
            double slope = (Height(j.Road, far) - za) / (far - near);
            double up = Math.Min(Math.Min(za - slope * near, za), z0 + Rise) - z0;
            if (up > 0.04) j.Up = up;
        }

        /// The road's height from the joint back: how long the curve is, its heights and slopes at both ends.
        static void Curve(Joint j)
        {
            double room = j.Road.End;
            j.Long = Math.Min(j.Up > 0.1 ? CurveLong : Easy, room);
            j.Z0 = j.Deck.Z[0];
            j.Z1 = Height(j.Road, j.Long) - 0.05;           // (the map's ground is that much under its roads)
            double d = Math.Min(6.0, j.Deck.End);
            j.M0 = Shapes.Clamp((j.Deck.Z[0] - Height(j.Deck, d)) / d, -0.08, 0.08);
            j.M1 = room > j.Long + 1 ? Shapes.Clamp((Height(j.Road, Math.Min(j.Long + 6, room)) - Height(j.Road, j.Long)) / 6, -0.08, 0.08) : 0;
        }

        static double OnCurve(Joint j, double s)
        {
            double l = j.Long, f = Shapes.Clamp(s / l, 0, 1), f2 = f * f, f3 = f2 * f;
            return (2 * f3 - 3 * f2 + 1) * j.Z0 + (f3 - 2 * f2 + f) * l * j.M0 + (3 * f2 - 2 * f3) * j.Z1 + (f3 - f2) * l * j.M1;
        }

        /// Height of the road's surface on the ground at `s` metres from the joint.
        static double LineZ(Joint j, double s) => (s < j.Long ? OnCurve(j, s) : Height(j.Road, s) - 0.05) - 0.01;

        // ------------------------------------------------------------ the ground

        static double Smooth(double from, double to, double x) { double f = Shapes.Clamp((x - from) / (to - from), 0, 1); return f * f * (3 - 2 * f); }

        static void Shape(TileData t, List<Way> ways, List<Joint> joints)
        {
            double side = t.Step; int w = t.N + 1; float[] h = t.Heights;
            var sum = new Dictionary<int, Vector2>(); var most = new Dictionary<int, double>();
            foreach (var j in joints)
            {
                var road = j.Road; var line = new List<Vector2>();
                double far = Math.Max(j.Long, Math.Min(road.End, Far));
                for (int q = 0; q < road.S.Count; q++) if (road.S[q] < far) line.Add(road.Points[q]);
                line.Add(At(road, far));
                double full = Math.Max(j.Left, j.Right) + 1.5 + side * 0.8;
                var box = Box.Of(line).Grow(full + Side); Vector2 end = box.End;
                int c0 = Math.Max(0, (int)Math.Ceiling(box.At.x / side)), c1 = Math.Min(w - 1, (int)Math.Floor(end.x / side));
                int r0 = Math.Max(0, (int)Math.Ceiling(box.At.y / side)), r1 = Math.Min(w - 1, (int)Math.Floor(end.y / side));
                if (c0 > c1 || r0 > r1) continue;
                var others = new List<Way>();
                for (int k = 0; k < ways.Count; k++)
                    if (ways[k].Kind != Kind.Walk && !road.Ways.Contains(k) && !j.Deck.Ways.Contains(k) && ways[k].Box.Grow(ways[k].Half + 3).Meets(box)) others.Add(ways[k]);
                for (int r = r0; r <= r1; r++)
                for (int c = c0; c <= c1; c++)
                {
                    int i = r * w + c;
                    var p = new Vector2((float)(c * (float)side), (float)(r * (float)side));
                    var near = Nearest(line, p);
                    sum.TryGetValue(i, out var had);
                    if (near.S < 0.01 && Shapes.Dot(p - j.At, j.Into) > 0.05)
                    {
                        // Where a street crosses right behind the bridge there is no room for a slab: the bank comes up to
                        // the deck from below.
                        if (!(road.Cross < side)) continue;
                        var under = Nearest(j.Deck.Points, p);
                        if (under.S < side + 1 && under.D < Math.Max(j.Left, j.Right) + side * 0.5)
                        {
                            double top = Height(j.Deck, under.S) - 0.06;
                            if (h[i] > top - 2.5 && h[i] < top && !Wet(t, p)) { sum[i] = had + new Vector2((float)top, 1); most[i] = 1; }
                        }
                        continue;
                    }
                    if (near.S > far - 0.01) continue;
                    Vector2 way = line[near.Q + 1] - line[near.Q];
                    bool right = Shapes.Cross(way, p - near.P) > 0 == (j.End == 1);      // as seen along the bridge
                    double wide = (right ? j.Right : j.Left) + 1.5 + side * 0.8;
                    // Behind the curve comes the road, where it lies higher than the ground of the map (railways on their
                    // banks), and slowly the old ground.
                    double weight = (1 - Smooth(wide, wide + Side, near.D)) * (1 - Smooth(j.Long, Math.Max(far, j.Long + 0.1), near.S));
                    if (weight <= 0.001) continue;
                    double z = LineZ(j, near.S);
                    if (near.D > j.Half + 3 && Wet(t, p)) continue;
                    // A road below or above that has nothing to do with this one keeps the ground that is nearer to it.
                    bool free = true;
                    foreach (var o in others)
                    {
                        if (!o.Box.Grow(o.Half + 4).Has(p)) continue;
                        var on = Nearest(o.Points, p);
                        if (near.D < j.Half && on.D > o.Half + 1.5 || on.D - o.Half > near.D - j.Half && (o.Bridge || near.D < j.Half + 3 || on.D > o.Half + 4)) continue;
                        double over = z - Shapes.Lerp(o.Z[on.Q], o.Z[on.Q + 1], on.F);
                        if (over > (o.Bridge ? 0.3 : 0.7) || over < -0.7 && near.D > j.Half) { free = false; break; }
                    }
                    if (!free) continue;
                    // (Between two roads side by side at different heights a post belongs to the nearer one.)
                    float much = (float)weight;
                    var more = new Vector2((float)((float)z * much), much);
                    more = new Vector2(more.x * much, more.y * much);
                    float less = (float)(0.05 + Math.Pow(Math.Max(near.D - j.Half, 0) / side, 4));
                    sum[i] = had + new Vector2(more.x / less, more.y / less);
                    most[i] = Math.Max(most.TryGetValue(i, out double m) ? m : 0, weight);
                }
            }
            foreach (var e in sum) h[e.Key] = (float)Shapes.Lerp(h[e.Key], (double)e.Value.x / e.Value.y, most[e.Key]);
        }

        static bool Wet(TileData t, Vector2 p)
        {
            int Cell(float x) => Math.Min((int)(x / 1000.0 * t.M), t.M - 1);
            return (t.Cover[Cell(p.y) * t.M + Cell(p.x)] & 127) == GroundPaint.Water;
        }

        /// The deck over the first metres of ground, from the joint outwards. It goes on where the ground can't come up to the
        /// road, because another road lies lower right beside it: then it stands on a wall there. What reaches into the next
        /// tile is built by that one.
        static void Slabs(TileData t, TileMap map, List<Joint> joints)
        {
            var here = Box.Tile;
            foreach (var j in joints)
            {
                double most = Math.Min(j.Road.End, j.Road.Cross - 1), length = Math.Min(SlabLong, most);
                bool corner = j.Corner > 0 || length < Step;
                if (length < Step) { most = Math.Min(j.Road.End, SlabLong); length = Math.Min(Step, most); }   // onto the crossing street, as far as the dip goes
                int n = (int)Math.Ceiling(length / Step);
                var at = new List<float>();
                for (int k = 0; k <= n; k++) at.Add((float)(length * k / n));
                while (at[at.Count - 1] + Step < most && here.Has(At(j.Road, at[at.Count - 1])) && !Fits(t, j, at[at.Count - 1])) at.Add((float)(at[at.Count - 1] + Step));
                var line = new List<Vector3>();
                bool whole = true;                          // nothing of it is left out at the joint
                for (int k = 1; k < at.Count; k++)
                {
                    if (!here.Has(At(j.Road, ((double)at[k - 1] + at[k]) * 0.5)))
                    {
                        whole = whole && line.Count > 0;
                        if (line.Count == 0) continue;
                        break;
                    }
                    for (int i = line.Count == 0 ? k - 1 : k; i <= k; i++)
                    {
                        var p = At(j.Road, at[i]);
                        line.Add(new Vector3(p.x, p.y, (float)(LineZ(j, at[i]) + Shapes.Lerp(0.022, 0.012, (double)i / at.Count))));
                    }
                }
                if (line.Count == 0) continue;
                // No wider than there is room beside buildings.
                double room = double.PositiveInfinity;
                Vector2 a0 = line[0], a1 = line[line.Count - 1];
                var box = Box.Of(new[] { a0, a1 }).Grow(Math.Max(j.Left, j.Right) + 61);
                foreach (var b in map.Buildings)
                {
                    var o = b.Outline;
                    if (o.Length < 3 || !box.Has(o[0])) continue;
                    for (int q = 0; q < o.Length; q++)
                    {
                        var (one, two) = Shapes.Nearest(a0, a1, o[q], o[(q + 1) % o.Length]);
                        room = Math.Min(room, Shapes.Distance(one, two));
                    }
                }
                j.Room = corner ? j.Half + 0.45 : Math.Max(room - 0.3, j.Half + 0.45);
                if (whole && j.Way.Own != null) j.Slab = line.GetRange(1, line.Count - 1); else j.Alone = line;
            }
        }

        static bool Fits(TileData t, Joint j, double s)
        {
            var p = At(j.Road, s); var way = Shapes.Unit(At(j.Road, s + 0.5) - At(j.Road, s - 0.5)); double z = LineZ(j, s);
            foreach (double off in new[] { -j.Half - 0.2, 0, j.Half + 0.2 })
            {
                var c = p + new Vector2(-way.y, way.x) * (float)off;
                if (Math.Abs(t.HeightAt(c.x, c.y) - z) > 0.06) return false;
            }
            return true;
        }

        // ------------------------------------------------------------ and back into the tile

        static float[] Filled(int n, double x) { var o = new float[n]; for (int k = 0; k < n; k++) o[k] = (float)x; return o; }

        static void Write(TileMap map, List<Way> ways, List<Joint> joints)
        {
            foreach (var j in joints)
            {
                var w = j.Way;
                if (j.Slab != null)
                {
                    if (j.End == 0) { w.Own.Before = j.Slab.ToArray(); w.Own.BeforeRoom = j.Room; }
                    else { w.Own.After = j.Slab.ToArray(); w.Own.AfterRoom = j.Room; }
                }
                else if (j.Alone != null)
                {
                    // (Its line runs away from the bridge, and left and right are those of the bridge.)
                    var piece = new Road
                    {
                        Class = w.Class, Width = w.Half * 2, Bridge = true, Slab = true, Name = "", Points = j.Alone.Select(p => new Vector2(p.x, p.y)).ToArray(), Z = j.Alone.Select(p => (double)p.z).ToArray(),
                        Left = Filled(j.Alone.Count, Math.Min(j.End == 0 ? j.Right : j.Left, j.Room)), Right = Filled(j.Alone.Count, Math.Min(j.End == 0 ? j.Left : j.Right, j.Room)),
                        OneWay = w.Source.OneWay, HasOneWay = w.Source.HasOneWay, Lanes = w.Source.Lanes
                    };
                    piece.Sidewalks = Math.Max(piece.Left[0], piece.Right[0]) > w.Half + SidewalkWidth - 0.1;
                    map.Roads.Add(piece);
                }
            }
            var gone = new HashSet<Road>(); var more = new List<Road>();
            foreach (var w in ways)
            {
                if (w.Own == null || !w.Bridge) continue;
                if (w.PartOf != null) { gone.Add(w.Own); more.AddRange(Rest(w)); continue; }
                for (int q = 0; q < w.Z.Length; q++) w.Own.Z[q] = w.Z[q];
                if (w.Left == null) continue;
                w.Own.Left = w.Left; w.Own.Right = w.Right;
                if (Math.Max(w.Left.Max(), w.Right.Max()) > w.Half + SidewalkWidth) { Rails(w, ways); w.Own.Sidewalks = true; }
            }
            // No sidewalk and no railing where another street starts at the same place.
            foreach (var j in joints)
            {
                var r = j.Way.Own;
                if (j.Corner == 0 || r?.Left == null) continue;
                foreach (bool left in new[] { true, false })
                {
                    var side = left ? r.Left : r.Right;
                    var mask = ((left ? r.LeftRails : r.RightRails) ?? new string('1', side.Length)).ToCharArray();
                    for (int q = 0; q < side.Length; q++)
                        if (Shapes.Distance(j.Way.Points[q], j.At) < j.Corner + 1.5)
                        {
                            side[q] = (float)(j.Half + 0.45);
                            if (q < mask.Length) mask[q] = '0';
                        }
                    if (left) r.LeftRails = new string(mask); else r.RightRails = new string(mask);
                }
            }
            // The ground roads, for signs and whatever else goes by them.
            foreach (var j in joints)
                foreach (int k in j.Road.Ways)
                    if (ways[k].Own != null)
                        for (int q = 0; q < ways[k].Points.Length; q++)
                        {
                            var near = Nearest(j.Road.Points, ways[k].Points[q]);
                            if (near.D < 0.05 && near.S < j.Long) ways[k].Own.Z[q] = OnCurve(j, near.S);
                        }
            if (gone.Count > 0) { map.Roads.RemoveAll(gone.Contains); map.Roads.AddRange(more); }
        }

        /// What a foot bridge that became part of a road bridge has beyond its ends: paths on the ground.
        static IEnumerable<Road> Rest(Way f)
        {
            var b = f.PartOf; int last = f.Points.Length - 1;
            for (int end = 0; end < 2; end++)
            {
                var line = new List<int>();
                for (int q = end == 0 ? 0 : last; q >= 0 && q <= last; q += end == 0 ? 1 : -1)
                {
                    line.Add(q);
                    var near = Nearest(b.Points, f.Points[q]);
                    var way = Shapes.Unit(b.Points[near.Q + 1] - b.Points[near.Q]);
                    if (Math.Abs(Shapes.Dot(way, f.Points[q] - near.P)) < 0.5) break;
                }
                if (line.Count >= 2 && line.Count <= last)
                    yield return new Road { Class = f.Class, Width = f.Half * 2, Name = "", Points = line.Select(q => f.Points[q]).ToArray(), Z = line.Select(q => (double)f.Z[q]).ToArray() };
            }
        }

        /// The railings of a deck that got wider: open where stairs or another deck come in.
        static void Rails(Way w, List<Way> ways)
        {
            var near = ways.Where(o => o.Bridge && o != w && o.PartOf == null && o.Box.Grow(o.Half + 1).Meets(w.Wide)).ToList();
            int last = w.Points.Length - 1;
            foreach (bool left in new[] { true, false })
            {
                var wide = left ? w.Left : w.Right;
                if (wide.Max() <= w.Half + SidewalkWidth) continue;
                var mask = new char[last + 1];
                for (int q = 0; q <= last; q++)
                {
                    var way = Shapes.Unit(w.Points[Math.Min(q + 1, last)] - w.Points[Math.Max(q - 1, 0)]);
                    var p = w.Points[q] + new Vector2(-way.y, way.x) * wide[q] * (left ? -1f : 1f);
                    bool open = false;
                    foreach (var o in near)
                    {
                        var on = Nearest(o.Points, p);
                        open |= on.D < o.Half + 1.2 && Math.Abs((double)o.Z[on.Q] - w.Z[q]) < 2.5;
                    }
                    mask[q] = open ? '0' : '1';
                }
                if (left) w.Own.LeftRails = new string(mask); else w.Own.RightRails = new string(mask);
            }
        }

        // ------------------------------------------------------------ for drawing and driving

        /// A bridge with the slabs at its ends.
        public sealed class Deck
        {
            public readonly List<Vector2> Points = new List<Vector2>();
            public readonly List<float> Z = new List<float>(), Left = new List<float>(), Right = new List<float>();
            public int First, Last;                         // the points of the bridge itself in it
        }

        public static Deck DeckOf(Road r)
        {
            var o = new Deck(); int cnt = r.Points.Length;
            double plain = r.Width * 0.5 + (r.Sidewalks ? SidewalkWidth : foot.Contains(r.Class) ? 0.15 : 0.45);
            void Add(Vector2 p, double z, int q, double most)
            {
                o.Points.Add(p); o.Z.Add((float)z);
                o.Left.Add((float)Math.Min(r.Left != null ? r.Left[q] : plain, most)); o.Right.Add((float)Math.Min(r.Right != null ? r.Right[q] : plain, most));
            }
            if (r.Before != null) for (int q = r.Before.Length - 1; q >= 0; q--) Add(r.Before[q], r.Before[q].z, 0, r.BeforeRoom);
            o.First = o.Points.Count; o.Last = o.First + cnt - 1;
            for (int q = 0; q < cnt; q++) Add(r.Points[q], r.Z[q], q, double.PositiveInfinity);
            if (r.After != null) foreach (var p in r.After) Add(p, p.z, cnt - 1, r.AfterRoom);
            return o;
        }
    }
}
