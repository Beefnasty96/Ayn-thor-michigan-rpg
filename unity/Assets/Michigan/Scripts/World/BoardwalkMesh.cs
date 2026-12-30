using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Draws the wooden walkways of a tile (Boardwalks): decks of boards, beams and piles under them, railings, stairs, benches
    /// (boardwalk_kit.gd). All decks at about the same height are one surface: what lies on another one is cut away, and the railing follows
    /// the outline of them all, open only where a path goes on. For Boardwalk.shader. Safe on worker threads.
    public sealed class BoardwalkMesh
    {
        public const double Sharp = 0.72;              // lines that turn more than this (cosine) get a round piece at the bend
        public const float RailView = 440;             // railings and benches are hidden farther away (from the middle of a piece)
        const double Tile = 1000, Cell = 6, Level = 0.8, Lift = 0.02, Thick = 0.26, Rail = 1.07, PostEvery = 2.0, In = 0.08, Piles = 3.2;   // Level: surfaces closer in height are one deck; Thick: of the edge beam; In: posts stand this far inside of the edge
        static readonly Color pine = new Color(0.52f, 0.41f, 0.29f), weathered = new Color(0.47f, 0.42f, 0.35f), cedar = new Color(0.56f, 0.40f, 0.26f), stone = new Color(0.62f, 0.61f, 0.58f);
        static readonly SimplexNoise tones = new SimplexNoise(19, (float)(1.0 / 900.0), 5);

        sealed class Shape
        {
            public Vector2[] Poly, UV; public double[] Z; public double U0, Za, Zb, Long, Area; public Vector2 A, Way; public Boardwalks.Line Line; public int Q;
            public bool[] Edges, Open; public bool Stairs, Stone; public Box Box;        // Edges: which are outside
        }

        struct Rim { public Vector3 A, B; public Vector2 Out; public bool Rail, Stone; }

        readonly TileData t; readonly TileMap map; readonly Boardwalks plan; readonly List<Road> around;
        readonly List<Shape> shapes = new List<Shape>(); readonly Dictionary<Vector2Int, List<int>> grid = new Dictionary<Vector2Int, List<int>>(); readonly List<Rim> rims = new List<Rim>();
        readonly Dictionary<int, MeshParts> deckAt = new Dictionary<int, MeshParts>(), railAt = new Dictionary<int, MeshParts>();
        public readonly List<MeshParts> Decks = new List<MeshParts>(), Rails = new List<MeshParts>();
        public readonly List<Vector3> Walk = new List<Vector3>(), Stop = new List<Vector3>();       // triangles: what one walks on, and railings

        BoardwalkMesh(TileData t, TileMap map, List<Road> around) { this.t = t; this.map = map; this.around = around; plan = map.Walks; }

        /// null: there are none. Before the driveways join the roads of the tile.
        public static BoardwalkMesh Draw(TileData t, TileMap map, List<Road> around, bool near)
        {
            if (map.Walks == null) return null;
            var o = new BoardwalkMesh(t, map, around); var here = Box.Tile.Grow(8);
            foreach (var l in o.plan.Lines) if (l.Own || near && here.Meets(l.Box)) o.Line(l);
            if (!near) { o.Simple(); return o; }
            o.Joints();
            foreach (var b in o.plan.Bays) o.Bay(b);
            o.Index(); o.Outline(); o.Surface(); o.Railings();
            foreach (var b in o.plan.Bays) o.Bench(b);
            foreach (var l in o.plan.Lines) if (l.Own) o.Under(l);
            return o;
        }

        double H(Vector2 p) => t.HeightAt(p.x, p.y);
        static float D(Vector2 a, Vector2 b) => Shapes.Distance(a, b);
        static Vector3 V(Vector2 p, double z) => new Vector3(p.x, (float)z, p.y);
        static Vector2 Flat(Vector3 v) => new Vector2(v.x, v.z);
        static Vector3 Up(double by) => new Vector3(0, (float)by, 0);
        static Color Dark(Color c, double by, float a = 0) { float f = (float)(1.0f - (float)by); return new Color(c.r * f, c.g * f, c.b * f, a); }
        static Color Light(Color c, double by) { float f = (float)by; return new Color(c.r + (1 - c.r) * f, c.g + (1 - c.g) * f, c.b + (1 - c.b) * f, 0); }
        static Color With(Color c, float a) { c.a = a; return c; }

        // ------------------------------------------------------------ the pieces of deck

        void Line(Boardwalks.Line l)
        {
            var pts = l.Points; int last = pts.Count - 1; double half = l.Half, along = 0; var ways = new Vector2[last];
            for (int q = 0; q < last; q++) ways[q] = Shapes.Unit(pts[q + 1] - pts[q]);
            // Per point and side: where the edge runs, before and after it (they differ at a sharp bend).
            Vector2[] before = new Vector2[last + 1], after = new Vector2[last + 1]; l.Sharp.Clear();
            for (int q = 0; q <= last; q++)
            {
                Vector2 a = ways[Math.Max(q - 1, 0)], b = ways[Math.Min(q, last - 1)], na = new Vector2(-a.y, a.x), nb = new Vector2(-b.y, b.x);
                if (Shapes.Dot(a, b) > Sharp)
                {
                    var n = Shapes.Unit(na + nb); float by = (float)Math.Max((double)Shapes.Dot(n, nb), 0.5);
                    before[q] = after[q] = new Vector2(n.x / by, n.y / by);
                }
                else { before[q] = na; after[q] = nb; l.Sharp.Add(q); }
            }
            for (int q = 0; q < last; q++)
            {
                double length = D(pts[q], pts[q + 1]), rise = Math.Abs((double)l.Z[q + 1] - l.Z[q]) / Math.Max(length, 0.01); Vector2 na = after[q] * (float)half, nb = before[q + 1] * (float)half;
                float h = (float)half, u0 = (float)along, u1 = (float)(along + length);
                // Corners against the clock as seen from above (v runs south): left is -n.
                shapes.Add(new Shape
                {
                    Poly = new[] { pts[q] - na, pts[q] + na, pts[q + 1] + nb, pts[q + 1] - nb }, Z = new double[] { l.Z[q], l.Z[q], l.Z[q + 1], l.Z[q + 1] },
                    UV = new[] { new Vector2(-h, u0), new Vector2(h, u0), new Vector2(h, u1), new Vector2(-h, u1) }, U0 = along, A = pts[q], Way = ways[q], Za = l.Z[q], Zb = l.Z[q + 1], Long = length, Line = l, Q = q, Area = length * half * 2,
                    Edges = new[] { q == 0 || l.Sharp.Contains(q), true, q == last - 1 || l.Sharp.Contains(q + 1), true }, Open = new[] { q == 0 && GoesOn(l, 0), false, q == last - 1 && GoesOn(l, 1), false },
                    Stairs = l.Stairs && rise > 0.13, Stone = l.Stone
                });
                along += length;
            }
        }

        /// Does the walk end on the ground or at a road there?
        bool GoesOn(Boardwalks.Line l, int end)
        {
            int q = end == 0 ? 0 : l.Points.Count - 1; var p = l.Points[q];
            return l.Ends[end] || p.x > 0 && p.y > 0 && p.x < Tile && p.y < Tile && l.Z[q] - H(p) < 0.35;
        }

        sealed class Meeting { public double Half; public Vector2 Way, At; public float Z; public int Count; public Boardwalks.Line Line; }

        /// Round pieces where lines meet and at sharp bends.
        void Joints()
        {
            var found = new Dictionary<int, Meeting>(); var order = new List<Meeting>();
            foreach (var l in plan.Lines)
            {
                if (!l.Own && !l.Box.Grow(8).Meets(Box.Tile)) continue;
                int last = l.Points.Count - 1;
                for (int q = 0; q <= last; q++)
                {
                    int n = l.Node[q];
                    if (q > 0 && q < last && !l.Sharp.Contains(q) && !l.Joints.Contains(n)) continue;
                    var way = Shapes.Unit(l.Points[Math.Min(q + 1, last)] - l.Points[Math.Max(q - 1, 0)]);
                    if (!found.TryGetValue(n, out var f)) { found[n] = f = new Meeting { Way = way, At = l.Points[q], Z = l.Z[q], Line = l }; order.Add(f); }
                    f.Count += q == 0 || q == last ? 1 : 2;
                    if (l.Half > f.Half) { f.Half = l.Half; f.Way = way; f.Line = l; }
                }
            }
            foreach (var f in order)
            {
                if (f.Count < 2) continue;
                double r = f.Half * 0.998; Vector2[] poly = new Vector2[8], uv = new Vector2[8]; var z = new double[8]; var all = new bool[8]; var w = f.Way;
                for (int k = 0; k < 8; k++)
                {
                    double angle = (float)(Math.PI * 2 * (k + 0.5) / 8); var o = new Vector2((float)Math.Cos(angle), (float)Math.Sin(angle)) * (float)r;
                    poly[k] = f.At + w * o.y - new Vector2(-w.y, w.x) * o.x; uv[k] = new Vector2(-o.x, o.y); z[k] = f.Z; all[k] = true;
                }
                if (Shapes.Clockwise(poly)) { Array.Reverse(poly); Array.Reverse(uv); }
                shapes.Add(new Shape { Poly = poly, Z = z, UV = uv, A = f.At, Way = w, Za = f.Z, Zb = f.Z, Long = 1, Q = -9, Area = r * r * 0.5, Edges = all, Open = new bool[8], Stone = f.Line.Stone });
            }
        }

        void Bay(Boardwalks.Bay b)
        {
            Vector2 w = b.Way * b.Size.x * 0.5f, a = b.P - b.Out * (float)b.In, far = b.P + b.Out * b.Size.y; double d = b.Slope * b.Size.x * 0.5; float x = (float)(b.Size.x * 0.5), y = b.Size.y;
            var poly = new[] { a - w, a + w, far + w, far - w }; var z = new[] { b.Z - d, b.Z + d, b.Z + d, b.Z - d }; var uv = new[] { new Vector2(0, -x), new Vector2(0, x), new Vector2(y, x), new Vector2(y, -x) };
            if (Shapes.Clockwise(poly)) { Array.Reverse(poly); Array.Reverse(uv); Array.Reverse(z); }
            shapes.Add(new Shape { Poly = poly, Z = z, UV = uv, A = b.P - w, Way = b.Way, Za = b.Z - d, Zb = b.Z + d, Long = b.Size.x, Q = -9, Area = (double)b.Size.x * b.Size.y, Edges = new[] { true, true, true, true }, Open = new bool[4] });
        }

        static int Floor(double x) => (int)Math.Floor(x / Cell);

        void Index()
        {
            for (int k = 0; k < shapes.Count; k++)
            {
                var s = shapes[k]; int n = s.Poly.Length;
                if (Shapes.Clockwise(s.Poly))
                {
                    // (Edges[q] runs from corner q to the next)
                    Array.Reverse(s.Poly); Array.Reverse(s.UV); Array.Reverse(s.Z); bool[] e = new bool[n], o = new bool[n];
                    for (int q = 0; q < n; q++) { e[q] = s.Edges[(2 * n - 2 - q) % n]; o[q] = s.Open[(2 * n - 2 - q) % n]; }
                    s.Edges = e; s.Open = o;
                }
                s.Box = Box.Of(s.Poly); var end = s.Box.End;
                for (int y = Floor(s.Box.At.y); y <= Floor(end.y); y++)
                for (int x = Floor(s.Box.At.x); x <= Floor(end.x); x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!grid.TryGetValue(key, out var l)) grid[key] = l = new List<int>();
                    l.Add(k);
                }
            }
        }

        static double ZAt(Shape s, Vector2 p) => Shapes.Lerp(s.Za, s.Zb, Shapes.Clamp(Shapes.Dot(p - s.A, s.Way) / Math.Max(s.Long, 0.01), 0, 1));

        readonly HashSet<int> seen = new HashSet<int>();

        /// The shapes around one.
        List<int> Others(int k)
        {
            var s = shapes[k]; var o = new List<int>(); seen.Clear(); var end = s.Box.End;
            for (int y = Floor(s.Box.At.y); y <= Floor(end.y); y++)
            for (int x = Floor(s.Box.At.x); x <= Floor(end.x); x++)
                if (grid.TryGetValue(new Vector2Int(x, y), out var l))
                    foreach (int i in l)
                    {
                        if (i == k || seen.Contains(i)) continue;
                        var b = shapes[i];
                        if (!b.Box.Grow(0.05).Meets(s.Box) || b.Line != null && b.Line == s.Line && Math.Abs(b.Q - s.Q) == 1 && !s.Line.Sharp.Contains(Math.Max(b.Q, s.Q))) continue;
                        seen.Add(i); o.Add(i);
                    }
            return o;
        }

        // ------------------------------------------------------------ outline

        static readonly Vector2[] tile = { new Vector2(0, 0), new Vector2(1000, 0), new Vector2(1000, 1000), new Vector2(0, 1000) };

        void Outline()
        {
            var mouths = Mouths();
            for (int k = 0; k < shapes.Count; k++)
            {
                var s = shapes[k]; var others = Others(k); int n = s.Poly.Length;
                for (int q = 0; q < n; q++)
                {
                    if (!s.Edges[q]) continue;
                    Vector2 a = s.Poly[q], b = s.Poly[(q + 1) % n]; double za = s.Z[q], zb = s.Z[(q + 1) % n], length = D(a, b);
                    if (length < 0.02) continue;
                    var parts = new List<Vector2> { new Vector2(0, 1) };
                    foreach (int o in others)
                    {
                        var on = Within(a, b, shapes[o].Poly, o < k ? 0.012 : -0.012);
                        if ((double)on.y - on.x < 0.001) continue;
                        double mid = ((double)on.x + on.y) * 0.5;
                        if (!(Math.Abs(ZAt(shapes[o], Shapes.Lerp(a, b, mid)) - Shapes.Lerp(za, zb, mid)) < Level)) continue;
                        parts = Less(parts, on);
                        if (parts.Count == 0) break;
                    }
                    if (parts.Count == 0) continue;
                    // Only what is in this tile.
                    var here = Within(a, b, tile, -0.001); var way = b - a; way = new Vector2(way.x / (float)length, way.y / (float)length); var away = new Vector2(way.y, -way.x);
                    Vector3 At(double f) => V(Shapes.Lerp(a, b, f), Shapes.Lerp(za, zb, f));
                    foreach (var p in parts)
                    {
                        var f = new Vector2(Math.Max(p.x, here.x), Math.Min(p.y, here.y));
                        if (((double)f.y - f.x) * length < 0.03) continue;
                        var railed = new List<Vector2>();
                        if (!s.Open[q]) railed.Add(f);
                        foreach (var (c, r, z) in mouths)
                        {
                            if (railed.Count == 0) break;
                            double by = Shapes.Dot(c - a, way), off = Math.Abs(Shapes.Cross(c - a, way));
                            if (off >= r || Math.Abs(Shapes.Lerp(za, zb, Shapes.Clamp(by / length, 0, 1)) - z) > 1) continue;
                            double w = Math.Sqrt(r * r - off * off);
                            railed = Less(railed, new Vector2((float)((by - w) / length), (float)((by + w) / length)));
                        }
                        rims.Add(new Rim { A = At(f.x), B = At(f.y), Out = away, Stone = s.Stone });
                        foreach (var r in railed) if (((double)r.y - r.x) * length > 0.03) rims.Add(new Rim { A = At(r.x), B = At(r.y), Out = away, Rail = true, Stone = s.Stone });
                    }
                }
            }
        }

        /// Which part of a-b lies in a convex shape (its corners run clockwise in x and south), made larger by `more`.
        static Vector2 Within(Vector2 a, Vector2 b, Vector2[] poly, double more)
        {
            double lo = 0, up = 1; int n = poly.Length;
            for (int q = 0; q < n; q++)
            {
                Vector2 p = poly[q], e = poly[(q + 1) % n] - p; double l = Shapes.Length(e);
                if (l < 1e-4) continue;
                var away = new Vector2(e.y / (float)l, -e.x / (float)l); double da = Shapes.Dot(away, a - p) - more, db = Shapes.Dot(away, b - p) - more;
                if (da > 0 && db > 0) return Vector2.zero;
                if (da > 0) lo = Math.Max(lo, da / (da - db)); else if (db > 0) up = Math.Min(up, da / (da - db));
            }
            return up > lo ? new Vector2((float)lo, (float)up) : Vector2.zero;
        }

        static List<Vector2> Less(List<Vector2> parts, Vector2 cut)
        {
            var o = new List<Vector2>();
            foreach (var p in parts)
            {
                if (cut.y <= p.x || cut.x >= p.y) { o.Add(p); continue; }
                if (cut.x > p.x + 0.0005) o.Add(new Vector2(p.x, cut.x));
                if (cut.y < p.y - 0.0005) o.Add(new Vector2(cut.y, p.y));
            }
            return o;
        }

        /// Where paths and roads on the ground come onto a deck: place, radius, height.
        List<(Vector2, double, double)> Mouths()
        {
            var o = new List<(Vector2, double, double)>(); var tested = new HashSet<int>();
            foreach (var list in new[] { map.Roads, around })
                foreach (var r in list)
                {
                    if (r.Bridge || r.IsWater || r.Drive != null) continue;
                    for (int q = 0; q < r.Points.Length - 1; q++)
                    {
                        Vector2 a = r.Points[q], b = r.Points[q + 1]; int steps = Math.Max(1, (int)Math.Ceiling(D(a, b) / Cell)); tested.Clear();
                        for (int k = 0; k <= steps; k++)
                        {
                            var at = Shapes.Lerp(a, b, (double)k / steps);
                            if (!grid.TryGetValue(new Vector2Int((int)Math.Floor(at.x / 6f), (int)Math.Floor(at.y / 6f)), out var l)) continue;
                            foreach (int i in l)
                            {
                                if (!tested.Add(i)) continue;
                                var poly = shapes[i].Poly;
                                for (int e = 0; e < poly.Length; e++)
                                {
                                    Vector2 c = poly[e], d = poly[(e + 1) % poly.Length];
                                    if (!Shapes.Meet(a, b, c, d, out var hit)) continue;
                                    double z = ZAt(shapes[i], hit);
                                    if (Math.Abs(z - H(hit)) > 0.45) continue;
                                    double sine = Math.Abs(Shapes.Cross(Shapes.Unit(b - a), Shapes.Unit(d - c)));
                                    o.Add((hit, Math.Min((r.Width * 0.5 + 0.25) / Math.Max(sine, 0.4), 6), z));
                                }
                            }
                        }
                    }
                }
            return o;
        }

        // ------------------------------------------------------------ drawing

        MeshParts For(bool rail, Vector2 p)
        {
            int At(float x) => Math.Min(Math.Max((int)Math.Floor(x / 250f), 0), 3);
            int key = At(p.y) * 4 + At(p.x); var d = rail ? railAt : deckAt;
            if (!d.TryGetValue(key, out var m)) { d[key] = m = MeshParts.New(); (rail ? Rails : Decks).Add(m); }
            return m;
        }

        /// The wood's colour at a place: it changes slowly over the map.
        Color Tone(Vector2 p, bool ofStone)
        {
            if (ofStone) return stone;
            double n = tones.At((float)(p.x + t.Key.x * Tile), (float)((t.Key.y + 1) * Tile - p.y)) * 2.6;
            return Color.LerpUnclamped(Color.LerpUnclamped(pine, weathered, (float)Shapes.Clamp(n, 0, 1)), cedar, (float)Shapes.Clamp(-n, 0, 1));
        }

        void Surface()
        {
            var order = new List<int>(); var rank = new int[shapes.Count];
            for (int k = 0; k < shapes.Count; k++) order.Add(k);
            Shapes.Sort(order, (a, b) => shapes[a].Area > shapes[b].Area);
            for (int r = 0; r < rank.Length; r++) rank[order[r]] = r;
            for (int k = 0; k < shapes.Count; k++)
            {
                var s = shapes[k];
                if (!Box.Tile.Meets(s.Box)) continue;
                if (s.Stairs) { Steps(s); continue; }
                var polys = new List<Vector2[]> { s.Poly }; bool cut = false; var mid = s.Box.Middle;
                foreach (int o in Others(k))
                {
                    var other = shapes[o];
                    if (rank[o] > rank[k] || other.Stairs || Math.Abs(ZAt(other, mid) - ZAt(s, mid)) > Level) continue;
                    var next = new List<Vector2[]>();
                    foreach (var p in polys)
                    {
                        var rest = Shapes.Without(p, other.Poly); bool turn = Shapes.Clockwise(p);
                        if (rest.Exists(r => Shapes.Clockwise(r) != turn)) next.Add(p); else next.AddRange(rest);       // (the other one lies all inside)
                    }
                    cut = cut || next.Count != 1 || next[0].Length != polys[0].Length || !next[0][0].Equals(polys[0][0]);
                    polys = next;
                    if (polys.Count == 0) break;
                }
                if (!Box.Tile.Holds(s.Box))
                {
                    var next = new List<Vector2[]>();
                    foreach (var p in polys) next.AddRange(Shapes.Both(p, tile));
                    polys = next; cut = true;
                }
                var m = For(false, mid); var tone = Tone(mid, s.Stone); bool high = ZAt(s, mid) - H(new Vector2(Mathf.Clamp(mid.x, 0, 1000), Mathf.Clamp(mid.y, 0, 1000))) > 0.9;
                foreach (var p in polys)
                {
                    Vector3[] pts = new Vector3[p.Length]; var uv = new Vector2[p.Length];
                    for (int i = 0; i < p.Length; i++)
                    {
                        var c = p[i]; double z = ZAt(s, c); bool known = false;
                        for (int q = 0; q < s.Poly.Length; q++) { var e = s.Poly[q] - c; if (Shapes.Dot(e, e) < 1e-4) { z = s.Z[q]; uv[i] = s.UV[q]; known = true; } }
                        if (!known) { var d = c - s.A; uv[i] = new Vector2(Shapes.Dot(new Vector2(-s.Way.y, s.Way.x), d), (float)(s.U0 + Shapes.Dot(s.Way, d))); }
                        pts[i] = V(c, z);
                    }
                    var tri = p.Length == 4 && !cut ? new[] { 0, 1, 2, 0, 2, 3 } : BuildingMesh.Triangles(p);
                    Face(m, pts, uv, tri, Up(Lift), true, With(tone, s.Stone ? 0 : 1));
                    foreach (int i in tri) Walk.Add(pts[i]);
                    if (high) Face(m, pts, uv, tri, Up(-0.10), false, Dark(tone, 0.45));
                }
            }
            // The beam along the edge.
            foreach (var r in rims)
            {
                if (r.Rail) continue;
                Quad(For(false, Flat(r.A + r.B) * 0.5f), r.A - Up(Thick), r.B - Up(Thick), r.B + Up(Lift), r.A + Up(Lift), V(r.Out, 0), Dark(Tone(Flat(r.A), r.Stone), 0.16));
            }
        }

        /// A piece of stairs: treads and risers across it. One walks up a slope.
        void Steps(Shape s)
        {
            var l = s.Line; int q = s.Q; Vector2 way = s.Way, side = new Vector2(-way.y, way.x) * (float)l.Half, a = l.Points[q], b = l.Points[q + 1]; double za = l.Z[q], zb = l.Z[q + 1];
            Walk.Add(V(a - side, za)); Walk.Add(V(a + side, za)); Walk.Add(V(b + side, zb)); Walk.Add(V(a - side, za)); Walk.Add(V(b + side, zb)); Walk.Add(V(b - side, zb));
            if (!Box.Tile.Has((a + b) * 0.5f)) return;
            var m = For(false, (a + b) * 0.5f); var tone = Tone(a, s.Stone); int n = Math.Max(1, Shapes.Round(Math.Abs(zb - za) / 0.175)); double up = Math.Sign(zb - za), rise = (zb - za) / n; float h = (float)l.Half;
            for (int k = 0; k < n; k++)
            {
                Vector2 p = Shapes.Lerp(a, b, (double)k / n), r = Shapes.Lerp(a, b, (double)(k + 1) / n);
                // The tread lies as high as the upper end of its stretch.
                double z = Math.Max(za + rise * k, za + rise * (k + 1)) - Math.Abs(rise) * 0.5 + Lift; var over = way * 0.03f * (float)up;
                Quad(m, V(p - side - over, z), V(p + side - over, z), V(r + side, z), V(r - side, z), Vector3.up, With(tone, s.Stone ? 0 : 0.5f), new Vector2(-h, 0), new Vector2(h, 0), new Vector2(h, 0.29f), new Vector2(-h, 0.29f));
                var front = up > 0 ? p : r; double foot = z - Math.Abs(rise) - 0.01;
                Quad(m, V(front - side, foot), V(front + side, foot), V(front + side, z), V(front - side, z), new Vector3(-way.x, 0, -way.y) * (float)up, Dark(tone, 0.30));
            }
        }

        /// Beams and piles that hold it up. (As in the Godot game, which forgets to go on along the line: only the first of its pieces, and
        /// later ones that are longer, have any.)
        void Under(Boardwalks.Line l)
        {
            if (l.Stone) return;
            var inner = new Box(0.5f, 0.5f, 999, 999); double s = 1.2;
            for (int q = 0; q < l.Points.Count - 1; q++)
            {
                Vector2 a = l.Points[q], b = l.Points[q + 1]; double length = D(a, b);
                while (s < length)
                {
                    double f = s / length; var p = Shapes.Lerp(a, b, f); double z = Shapes.Lerp(l.Z[q], l.Z[q + 1], f); float by = (float)Math.Max(length, 0.01); Vector2 way = new Vector2((b.x - a.x) / by, (b.y - a.y) / by), side = new Vector2(-way.y, way.x);
                    double ground = H(p), high = z - ground;
                    s += high < 2.6 ? Piles : high < 7 ? Piles * 2 : 14;
                    if (!inner.Has(p) || high < 0.42 || SomethingBelow(p, l.Half + 0.5, z)) continue;
                    var m = For(false, p); var tone = Dark(Tone(p, false), 0.34); double thick = high < 4 ? 0.11 : 0.16, off = l.Half - 0.16;
                    Block(m, p, side, l.Half - 0.03, 0.09, z - Thick - 0.14, z - 0.10, tone);
                    foreach (double e in new[] { -off, off }) { var c = p + side * (float)e; Block(m, c, side, thick, thick, H(c) - 0.4, z - Thick - 0.1, tone, false); }
                    if (high > 3)                      // crossed braces
                        foreach (float e in new[] { -1f, 1f }) Bar(m, V(p - side * (float)off * e, ground + 0.5), V(p + side * (float)off * e, z - 0.5), 0.05, 0.05, tone);
                }
            }
        }

        List<(Vector2[] pts, double half, Box box)> streets;

        bool SomethingBelow(Vector2 p, double wide, double z)
        {
            if (streets == null)
            {
                streets = new List<(Vector2[], double, Box)>();
                foreach (var r in map.Roads) if (!r.IsWater && !r.Boards && r.Points.Length >= 2) streets.Add((r.Points, r.Width * 0.5, Box.Of(r.Points).Grow(r.Width * 0.5 + 2)));
            }
            foreach (var (pts, half, box) in streets) if (box.Has(p) && BridgeEnds.Nearest(pts, p).D < half + wide) return true;
            if (grid.TryGetValue(new Vector2Int((int)Math.Floor(p.x / 6f), (int)Math.Floor(p.y / 6f)), out var l))
                foreach (int k in l) if (ZAt(shapes[k], p) < z - Level && Shapes.Inside(p, shapes[k].Poly)) return true;
            return false;
        }

        // ------------------------------------------------------------ railings

        void Railings()
        {
            // Pieces of the outline that go on from each other, in one line.
            var some = rims.FindAll(r => r.Rail); var starts = new Dictionary<Vector2Int, List<int>>(); int n = some.Count;
            Vector2Int Key(Vector3 p) => new Vector2Int((int)Math.Floor(p.x * 8f), (int)Math.Floor(p.z * 8f));
            for (int k = 0; k < n; k++)
            {
                var key = Key(some[k].A);
                if (!starts.TryGetValue(key, out var l)) starts[key] = l = new List<int>();
                l.Add(k);
            }
            var after = new int[n]; bool[] hasBefore = new bool[n], used = new bool[n];
            for (int k = 0; k < n; k++)
            {
                after[k] = -1; var e = some[k].B; var key = Key(e); double best = 0.11;
                for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++)
                    if (starts.TryGetValue(key + new Vector2Int(x, y), out var l))
                        foreach (int o in l)
                        {
                            var s = some[o].A; double d = Shapes.Length(new Vector2(s.x - e.x, s.z - e.z));
                            if (o != k && d < best && Math.Abs((double)s.y - e.y) < 0.35 && !hasBefore[o]) { best = d; after[k] = o; }
                        }
                if (after[k] >= 0) hasBefore[after[k]] = true;
            }
            for (int turn = 0; turn < 2; turn++)
                for (int k = 0; k < n; k++)
                {
                    if (used[k] || turn == 0 && hasBefore[k]) continue;
                    var line = new List<Vector3> { some[k].A };
                    for (int i = k; i >= 0 && !used[i]; i = after[i]) { used[i] = true; line.Add(some[i].B); }
                    Railing(line, turn == 1, some[k].Stone);
                }
        }

        void Railing(List<Vector3> raw, bool closed, bool ofStone)
        {
            var line = Simpler(raw); double all = 0; int last = line.Count - 1;
            for (int q = 0; q < last; q++) all += KitParts.Length(line[q + 1] - line[q]);
            if (all < 0.45 || line.Count < 2) return;
            // Posts at the ends and bends, and evenly between.
            var posts = new List<Vector3>(); var normals = new Vector2[last]; double Far(int q) => Shapes.Length(Flat(line[q + 1] - line[q]));
            for (int q = 0; q < last; q++) { var w = Shapes.Unit(new Vector2(line[q + 1].x - line[q].x, line[q + 1].z - line[q].z)); normals[q] = new Vector2(w.y, -w.x); }
            for (int q0 = 0; q0 < last;)
            {
                int q1 = q0 + 1; double length = 0;
                while (q1 < last && Shapes.Dot(normals[q1 - 1], normals[q1]) > 0.965) q1++;
                for (int q = q0; q < q1; q++) length += Far(q);
                int n = Math.Max(1, (int)Math.Ceiling(length / PostEvery - 0.15));
                for (int k = 0; k < n + (q1 == last && !closed ? 1 : 0); k++)
                {
                    double s = length * k / n; int q = q0;
                    while (q < q1 - 1 && s > Far(q)) { s -= Far(q); q++; }
                    var p = KitParts.Lerp(line[q], line[q + 1], Shapes.Clamp(s / Math.Max(Far(q), 0.001), 0, 1)); var nor = normals[q];
                    if (k == 0 && (q0 > 0 || closed))
                    {
                        var other = q0 > 0 ? normals[q0 - 1] : normals[last - 1]; double dot = Shapes.Dot(nor, other);
                        if (dot > -0.9) { float by = (float)Math.Max(Math.Sqrt((1 + dot) * 0.5), 0.45); nor = Shapes.Unit(nor + other); nor = new Vector2(nor.x / by, nor.y / by); }
                    }
                    // Not right at the opening.
                    posts.Add(p - new Vector3(nor.x, 0, nor.y) * (float)In);
                }
                q0 = q1;
            }
            if (closed && posts.Count > 1) posts.Add(posts[0]);
            var tone = ofStone ? new Color(0.20f, 0.21f, 0.22f) : Tone(Flat(line[0]), false); Color dark = Dark(tone, 0.12), light = Light(tone, 0.06), own = With(tone, 0);
            for (int k = 0; k < posts.Count; k++)
            {
                var p = posts[k]; var m = For(true, Flat(p)); var way = Vector2.right;
                if (posts.Count > 1) way = Shapes.Unit(Flat(posts[Math.Min(k + 1, posts.Count - 1)] - posts[Math.Max(k - 1, 0)]));
                if (k == 0 || !closed || k < posts.Count - 1) Block(m, Flat(p), way, 0.045, 0.045, p.y - 0.18, p.y + Rail, dark, false);
                if (k + 1 >= posts.Count) break;
                var b = posts[k + 1];
                if (Shapes.Length(Flat(b - p)) < 0.06) continue;
                Bar(m, p + Up(Rail + 0.02), b + Up(Rail + 0.02), 0.075, 0.02, light);
                foreach (double h in new[] { 0.90, 0.60, 0.30 }) Bar(m, p + Up(h), b + Up(h), 0.018, 0.045, own);
                Vector3 up = Up(Rail + 0.04), low = Up(-0.1);
                Stop.Add(p + low); Stop.Add(p + up); Stop.Add(b + up); Stop.Add(p + low); Stop.Add(b + up); Stop.Add(b + low);
            }
        }

        static Vector3 Nearest(Vector3 p, Vector3 a, Vector3 b)
        {
            Vector3 n = b - a; float l = Vector3.Dot(n, n);
            if (l < 1e-20f) return a;
            float d = Vector3.Dot(n, p - a) / l;
            return d <= 0 ? a : d >= 1 ? b : a + n * d;
        }

        /// Without points that hardly matter.
        static List<Vector3> Simpler(List<Vector3> line)
        {
            var keep = new List<Vector3> { line[0] };
            for (int a = 0; a < line.Count - 1;)
            {
                int b = a + 1;
                while (b + 1 < line.Count && b - a < 12)
                {
                    bool good = true;
                    for (int k = a + 1; k <= b && good; k++) { var c = Nearest(line[k], line[a], line[b + 1]); good = !(Shapes.Length(Flat(c - line[k])) > 0.045 || Math.Abs((double)c.y - line[k].y) > 0.03); }
                    if (!good) break;
                    b++;
                }
                if (KitParts.Length(line[b] - keep[keep.Count - 1]) > 0.04 || b == line.Count - 1) keep.Add(line[b]);
                a = b;
            }
            return keep;
        }

        // ------------------------------------------------------------ benches

        /// A bench that looks out over the railing of a bay.
        void Bench(Boardwalks.Bay b)
        {
            Vector2 o = b.Out, way = new Vector2(-o.y, o.x);
            // At the end of a walk it stands across from it, at the far railing: one comes in from this side.
            var p = b.P + o * (float)(b.End ? b.Size.y - 0.95 : 0.35); var m = For(true, p); double z = b.Z + Lift, wide = b.Size.x > 3 ? 0.9 : 0.6; var tone = Light(Tone(p, false), 0.05); var dark = new Color(0.17f, 0.18f, 0.18f, 0);
            for (int k = 0; k < 3; k++) Block(m, p + o * (float)(0.06 + k * 0.145), way, wide, 0.062, z + 0.43, z + 0.47, tone);
            for (int k = 0; k < 2; k++) Block(m, p + o * (float)(-0.035 - k * 0.035), way, wide, 0.018, z + 0.55 + k * 0.17, z + 0.68 + k * 0.17, tone);
            foreach (double e in new[] { -wide + 0.18, wide - 0.18 })
            {
                var c = p + way * (float)e;
                Block(m, c + o * 0.36f, way, 0.025, 0.025, z, z + 0.43, dark, false); Block(m, c - o * 0.03f, way, 0.025, 0.025, z, z + 0.86, dark, false); Block(m, c + o * 0.17f, way, 0.025, 0.21, z + 0.39, z + 0.43, dark);
            }
            // Solid, up to the seat and the back.
            foreach (var (near, far, high) in new[] { (-0.08, 0.40, 0.47), (-0.09, 0.0, 0.88) })
            {
                var w = way * (float)wide; var ring = new[] { p + o * (float)near - w, p + o * (float)near + w, p + o * (float)far + w, p + o * (float)far - w };
                for (int k = 0; k < 4; k++)
                {
                    Vector2 u = ring[k], v = ring[(k + 1) % 4];
                    Walk.Add(V(u, z)); Walk.Add(V(v, z)); Walk.Add(V(v, z + high)); Walk.Add(V(u, z)); Walk.Add(V(v, z + high)); Walk.Add(V(u, z + high));
                }
                foreach (int k in new[] { 0, 1, 2, 0, 2, 3 }) Walk.Add(V(ring[k], z + high));
            }
        }

        // ------------------------------------------------------------ far away

        void Simple()
        {
            foreach (var s in shapes)
            {
                var m = For(false, s.A); var tone = Tone(s.A, s.Stone); var c = new Vector3[4]; var dark = Dark(tone, 0.2);
                for (int q = 0; q < 4; q++) c[q] = V(s.Poly[q], s.Z[q] + Lift);
                Quad(m, c[0], c[1], c[2], c[3], Vector3.up, With(tone, 0));
                for (int q = 1; q < 4; q += 2)
                {
                    Vector3 a = c[q], b = c[(q + 1) % 4]; var o = new Vector2(-s.Way.y, s.Way.x) * (q == 1 ? 1f : -1f);
                    Quad(m, a - Up(0.4), b - Up(0.4), b + Up(0.7), a + Up(0.7), V(o, 0), dark);
                }
            }
        }

        // ------------------------------------------------------------ mesh

        static void Quad(MeshParts m, Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3, Vector3 normal, Color c, Vector2 u0 = default, Vector2 u1 = default, Vector2 u2 = default, Vector2 u3 = default)
        {
            int i = m.Count;
            m.Add(p0, normal, c, u0, Vector2.zero); m.Add(p1, normal, c, u1, Vector2.zero); m.Add(p2, normal, c, u2, Vector2.zero); m.Add(p3, normal, c, u3, Vector2.zero);
            bool right = (double)Vector3.Dot(Vector3.Cross(p2 - p0, p1 - p0), normal) + Vector3.Dot(Vector3.Cross(p3 - p0, p2 - p0), normal) >= 0; var t = m.Triangles;
            t.Add(i); t.Add(right ? i + 1 : i + 2); t.Add(right ? i + 2 : i + 1); t.Add(i); t.Add(right ? i + 2 : i + 3); t.Add(right ? i + 3 : i + 2);
        }

        static void Face(MeshParts m, Vector3[] pts, Vector2[] uv, IReadOnlyList<int> tri, Vector3 by, bool up, Color c)
        {
            int i = m.Count; var normal = up ? Vector3.up : Vector3.down;
            for (int q = 0; q < pts.Length; q++) m.Add(pts[q] + by, normal, c, uv[q], Vector2.zero);
            for (int k = 0; k < tri.Count; k += 3)
            {
                var a = pts[tri[k]]; bool turned = Vector3.Dot(Vector3.Cross(pts[tri[k + 2]] - a, pts[tri[k + 1]] - a), normal) < 0;
                m.Triangles.Add(i + tri[k]); m.Triangles.Add(i + tri[turned ? k + 2 : k + 1]); m.Triangles.Add(i + tri[turned ? k + 1 : k + 2]);
            }
        }

        /// Upright box: half sizes along `ax` and across.
        static void Block(MeshParts m, Vector2 p, Vector2 ax, double hx, double hy, double z0, double z1, Color c, bool below = true)
        {
            var ay = new Vector2(-ax.y, ax.x); Vector2 x = ax * (float)hx, y = ay * (float)hy; var k = new[] { p - x - y, p + x - y, p + x + y, p - x + y }; var normals = new[] { -ay, ax, ay, -ax };
            for (int q = 0; q < 4; q++) { Vector2 a = k[q], b = k[(q + 1) % 4]; Quad(m, V(a, z0), V(b, z0), V(b, z1), V(a, z1), V(normals[q], 0), c); }
            Quad(m, V(k[0], z1), V(k[1], z1), V(k[2], z1), V(k[3], z1), Vector3.up, c);
            if (below) Quad(m, V(k[0], z0), V(k[1], z0), V(k[2], z0), V(k[3], z0), Vector3.down, c);
        }

        /// Beam from a to b, half as wide and high as given.
        static void Bar(MeshParts m, Vector3 a, Vector3 b, double wide, double high, Color c)
        {
            Vector3 d = KitParts.Unit(b - a), s = KitParts.Unit(Vector3.Cross(d, Vector3.up)) * (float)wide, side = KitParts.Unit(s), u = Vector3.Cross(side, d) * (float)high, top = KitParts.Unit(u);
            Quad(m, a + s - u, b + s - u, b + s + u, a + s + u, side, c); Quad(m, a - s - u, b - s - u, b - s + u, a - s + u, -side, c);
            Quad(m, a - s + u, b - s + u, b + s + u, a + s + u, top, c); Quad(m, a - s - u, b - s - u, b + s - u, a + s - u, -top, c);
        }
    }
}
