using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// How high the water stands at a place of a tile.
    public sealed class WaterLevels
    {
        const float Cell = 32;
        readonly List<float> tri = new List<float>();         // x, y, height of each corner
        readonly Dictionary<Vector2Int, List<int>> cells = new Dictionary<Vector2Int, List<int>>();

        static int Floor(float x) => (int)Math.Floor(x / Cell);

        public WaterLevels(TileMap map)
        {
            foreach (var w in map.Waters) foreach (int k in w.Triangles) { tri.Add(w.Corners[k * 5]); tri.Add(w.Corners[k * 5 + 1]); tri.Add(w.Corners[k * 5 + 2]); }
            for (int q = 0; q < tri.Count - 8; q += 9)
            {
                Vector2 a = At(q), b = At(q + 3), c = At(q + 6), lo = Vector2.Min(Vector2.Min(a, b), c), up = Vector2.Max(Vector2.Max(a, b), c);
                for (int y = Floor(lo.y); y <= Floor(up.y); y++)
                for (int x = Floor(lo.x); x <= Floor(up.x); x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!cells.TryGetValue(key, out var l)) cells[key] = l = new List<int>();
                    l.Add(q);
                }
            }
        }

        Vector2 At(int q) => new Vector2(tri[q], tri[q + 1]);

        /// Minus infinity: no water there.
        public double Level(Vector2 p)
        {
            double o = double.NegativeInfinity;
            if (!cells.TryGetValue(new Vector2Int(Floor(p.x), Floor(p.y)), out var l)) return o;
            foreach (int q in l)
            {
                Vector2 a = At(q), b = At(q + 3), c = At(q + 6);
                if (!Shapes.Inside(p, a, b, c)) continue;
                double whole = Shapes.Cross(b - a, c - a);
                if (Math.Abs(whole) < 1e-6) continue;
                double fb = Shapes.Cross(p - a, c - a) / whole, fc = Shapes.Cross(b - a, p - a) / whole;
                o = Math.Max(o, tri[q + 2] * (1 - fb - fc) + tri[q + 5] * fb + tri[q + 8] * fc);
            }
            return o;
        }
    }

    /// Wooden walkways: river walks, boardwalks in nature areas, docks and foot bridges, and the stairs of paths (boardwalks.gd; the reasons
    /// are there). The map has each of them as many short lines, at heights that don't always fit together. Plan makes one network of them:
    ///   * lines that touch or cross at about the same height are joined there,
    ///   * every joint gets one height, and nothing is steeper than Slope: over the ground and the water, as high as the map says over roads,
    ///     and down to the ground where a path or street goes on. If it can't get down in time, the walk goes on along the path until it is
    ///     down, or gets stairs,
    ///   * where a walk meets another tile it keeps the height that both know.
    /// The heights go back into the roads of the tile (Road.Boards: BoardwalkMesh draws it, not BridgeMesh). Also places for benches and
    /// overlooks. The last part of BridgeEnds.Prepare. Safe on worker threads.
    public sealed class Boardwalks
    {
        const double Slope = 0.08, StairSlope = 0.62, DownSlope = 0.10, Piece = 2.5, OverGround = 0.10, OverWater = 0.55, OnGround = 0.03, Tile = 1000, GroundStairs = 0.45;
        const double Same = 1.9;                       // lines closer in height than this belong together where they cross: nobody fits between
        static readonly Vector2 BaySize = new Vector2(4.6f, 2.3f);       // an overlook beside the walk: along it, and how far out
        const double BayEvery = 70, LongWalk = 45;     // only walks this long have any
        const double None = double.PositiveInfinity; const float NoneF = float.PositiveInfinity;

        public sealed class Line
        {
            public string Class; public double Half; public List<Vector2> Points; public List<float> Z; public List<int> Node = new List<int>();
            public bool Own, Stairs, Stone, Ground, Down;       // Own: in this tile; Ground: steps that lie on the ground; Down: made here to get down
            public Road Road; public Box Box; public readonly bool[] Ends = new bool[2]; public readonly HashSet<int> Joints = new HashSet<int>(), Sharp = new HashSet<int>();
        }

        public sealed class Bay { public Vector2 P, Way, Out, Size; public double Z, Slope, In; public bool End; }

        public readonly List<Line> Lines = new List<Line>(); public readonly List<Bay> Bays = new List<Bay>(); public readonly Keep Keep = new Keep();

        readonly TileData t; readonly TileMap map; readonly List<BridgeEnds.Way> ways; readonly Func<List<Neighbour>> houses; WaterLevels waters;
        // joints and pieces of the lines
        readonly List<Vector2> at = new List<Vector2>(); List<float> z = new List<float>();          // as the map has it, then as solved
        readonly List<int> count = new List<int>(), from = new List<int>(), to = new List<int>();    // count: how many pieces of line start there
        readonly Dictionary<Vector2Int, List<int>> where = new Dictionary<Vector2Int, List<int>>(); readonly List<float> length = new List<float>(), steep = new List<float>();
        readonly HashSet<Vector2Int> open = new HashSet<Vector2Int>();                               // ends at the deck of a road bridge
        List<(Vector2 at, double z, double wide)> level = new List<(Vector2, double, double)>();     // places where ways meet

        Boardwalks(TileData t, TileMap map, List<BridgeEnds.Way> ways, Func<List<Neighbour>> houses) { this.t = t; this.map = map; this.ways = ways; this.houses = houses; }

        /// null: there are none.
        internal static Boardwalks Plan(TileData t, TileMap map, List<BridgeEnds.Way> ways, Func<List<Neighbour>> houses)
        {
            var o = new Boardwalks(t, map, ways, houses);
            o.Collect();
            if (o.Lines.Count == 0) return null;
            o.waters = new WaterLevels(map);
            o.Join(); o.Number(); o.Landings(); o.Number(); o.Solve(); o.Number(); o.Write(); o.PlaceBays(); o.FillKeep();
            return o;
        }

        static float D(Vector2 a, Vector2 b) => Shapes.Distance(a, b);
        double H(Vector2 p) => t.HeightAt(p.x, p.y);
        static Vector2 Clamp(Vector2 p, float low, float high) => new Vector2(Mathf.Clamp(p.x, low, high), Mathf.Clamp(p.y, low, high));
        static Vector2 InTile(Vector2 p) => Clamp(p, 0, 1000);
        static Vector2 Turn(double angle) { double a = (float)angle; return new Vector2((float)Math.Cos(a), (float)Math.Sin(a)); }

        // ------------------------------------------------------------ the lines

        void Collect()
        {
            foreach (var w in ways)
            {
                if (w.Kind != BridgeEnds.Kind.Walk || w.Landmark || w.PartOf != null) continue;
                bool stairs = w.Class == "steps", own = w.Own != null;
                if (!w.Bridge && !(stairs && own && Climbs(w))) continue;
                bool stone = !w.Bridge && !InNature(w), first = true;
                foreach (var (part, high) in Cut(w.Points, w.Z, own))
                {
                    var pts = new List<Vector2> { part[0] }; var zs = new List<float> { high[0] }; int end = part.Count - 1;
                    for (int q = 1; q <= end; q++)
                    {
                        var c = part[q]; var a = pts[pts.Count - 1]; double far = D(a, c);
                        if (far < 0.12)
                        {
                            if (q == end && pts.Count > 1) { pts[pts.Count - 1] = c; zs[zs.Count - 1] = high[q]; }
                            continue;
                        }
                        double z0 = zs[zs.Count - 1]; int n = (int)Math.Ceiling(far / Piece);
                        for (int k = 1; k <= n; k++) { pts.Add(Shapes.Lerp(a, c, (double)k / n)); zs.Add((float)Shapes.Lerp(z0, high[q], (double)k / n)); }
                    }
                    if (pts.Count < 2) continue;
                    var road = w.Own;
                    if (own && !first) { road = w.Own.Copy(); map.Roads.Add(road); }        // it leaves the tile and comes back
                    first = false;
                    Lines.Add(new Line { Class = w.Class, Half = Shapes.Clamp(w.Half, 0.6, 6), Points = pts, Z = zs, Own = own, Road = road, Stairs = stairs, Stone = stone, Ground = !w.Bridge, Box = Box.Of(pts) });
                }
                if (own && first) w.Own.Boards = true;                                      // nothing left to draw
            }
        }

        /// The parts of a line that lie in the tile (`inside`), or around it. The map's lines reach a little over the edge, and both tiles
        /// have that piece.
        static List<(List<Vector2>, List<float>)> Cut(Vector2[] pts, float[] zs, bool inside)
        {
            var o = new List<(List<Vector2>, List<float>)>(); var run = new List<Vector2>(); var high = new List<float>(); var at = new List<double>();
            for (int q = 0; q < pts.Length - 1; q++)
            {
                Vector2 a = pts[q], b = pts[q + 1]; at.Clear(); at.Add(0); at.Add(1);
                for (int axis = 0; axis < 2; axis++)
                    for (double edge = 0; edge <= Tile; edge += Tile)
                        if ((a[axis] - edge) * (b[axis] - edge) < 0) at.Add((edge - a[axis]) / ((double)b[axis] - a[axis]));
                at.Sort();
                for (int k = 0; k < at.Count - 1; k++)
                {
                    if (at[k + 1] - at[k] < 1e-6) continue;
                    if (Box.Tile.Has(Shapes.Lerp(a, b, (at[k] + at[k + 1]) * 0.5)) != inside)
                    {
                        if (run.Count > 1) o.Add((run, high));
                        run = new List<Vector2>(); high = new List<float>();
                        continue;
                    }
                    if (run.Count == 0) { run.Add(Shapes.Lerp(a, b, at[k])); high.Add((float)Shapes.Lerp(zs[q], zs[q + 1], at[k])); }
                    run.Add(Shapes.Lerp(a, b, at[k + 1])); high.Add((float)Shapes.Lerp(zs[q], zs[q + 1], at[k + 1]));
                }
            }
            if (run.Count > 1) o.Add((run, high));
            return o;
        }

        /// Steps on the ground worth building.
        bool Climbs(BridgeEnds.Way w)
        {
            Vector2 a = w.Points[0], b = w.Points[w.Points.Length - 1]; var here = new Box(1, 1, 998, 998);
            return here.Has(a) && here.Has(b) && Math.Abs(H(a) - H(b)) > GroundStairs && D(a, b) > 1;
        }

        /// Do paths lead there, or is it in the woods or at the water? Else it is a stair in town.
        bool InNature(BridgeEnds.Way w)
        {
            foreach (var p in new[] { w.Points[0], w.Points[w.Points.Length - 1] })
            {
                int m = t.M; int Cell(float x) => Math.Min(Math.Max((int)(x / Tile * m), 0), m - 1);
                int land = t.Cover[Cell(p.y) * m + Cell(p.x)] & 127;
                if (land == GroundPaint.Tree || land == GroundPaint.Water || land == GroundPaint.Wetland || land == GroundPaint.Shrub) return true;
                foreach (var o in ways)
                    if (o.Kind == BridgeEnds.Kind.Walk && (o.Bridge || o.Class == "path") && o != w && (D(o.Points[0], p) < 0.3 || D(o.Points[o.Points.Length - 1], p) < 0.3)) return true;
            }
            return false;
        }

        struct More { public int After; public Vector2 At; public double Z; }          // After: which of the points (-1: before the first); Z: NaN: as high as the line is

        /// Points where lines cross or touch, though the map doesn't say so.
        void Join()
        {
            var more = Lines.Select(_ => new List<More>()).ToArray();
            for (int a = 0; a < Lines.Count; a++)
                for (int b = a + 1; b < Lines.Count; b++)
                {
                    Line la = Lines[a], lb = Lines[b]; double near = la.Half + lb.Half;
                    if (!la.Box.Grow(near).Meets(lb.Box.Grow(0.1))) continue;
                    for (int i = 0; i < la.Points.Count - 1; i++)
                    {
                        var box = new Box { At = la.Points[i] }.With(la.Points[i + 1]).Grow(0.05);
                        if (!box.Touches(lb.Box)) continue;
                        for (int j = 0; j < lb.Points.Count - 1; j++)
                        {
                            if (!box.Meets(new Box { At = lb.Points[j] }.With(lb.Points[j + 1]).Grow(0.05))) continue;
                            if (!Shapes.Meet(la.Points[i], la.Points[i + 1], lb.Points[j], lb.Points[j + 1], out var hit) || !(Math.Abs((double)la.Z[i] - lb.Z[j]) < Same)) continue;
                            more[a].Add(new More { After = i, At = hit, Z = double.NaN }); more[b].Add(new More { After = j, At = hit, Z = double.NaN });
                        }
                    }
                    for (int turn = 0; turn < 2; turn++)
                    {
                        int k = turn == 0 ? a : b, m = turn == 0 ? b : a; Line one = Lines[k], other = Lines[m];
                        for (int end = 0; end < 2; end++)
                        {
                            int e = end == 0 ? 0 : one.Points.Count - 1; var p = one.Points[e];
                            if (!other.Box.Grow(other.Half + 0.3).Has(p) || D(p, other.Points[0]) < 0.15 || D(p, other.Points[other.Points.Count - 1]) < 0.15) continue;
                            var on = BridgeEnds.Nearest(other.Points, p); double oz = Shapes.Lerp(other.Z[on.Q], other.Z[on.Q + 1], on.F);
                            if (!(on.D < other.Half + 0.3) || !(Math.Abs(oz - one.Z[e]) < Same)) continue;
                            more[m].Add(new More { After = on.Q, At = on.P, Z = double.NaN });
                            if (on.D > 0.1) more[k].Add(new More { After = end == 0 ? -1 : one.Points.Count, At = on.P, Z = oz });
                        }
                    }
                }
            for (int k = 0; k < more.Length; k++) if (more[k].Count > 0) Insert(Lines[k], more[k]);
        }

        /// Puts points into a line.
        static void Insert(Line l, List<More> points)
        {
            var pts = new List<Vector2>(); var zs = new List<float>(); int n = l.Points.Count;
            void Add(Vector2 p, double height) { if (pts.Count > 0 && D(pts[pts.Count - 1], p) < 0.02) return; pts.Add(p); zs.Add((float)height); }
            for (int q = -1; q <= n; q++)
            {
                bool inside = q >= 0 && q < n;
                if (inside) Add(l.Points[q], l.Z[q]);
                var here = points.FindAll(p => p.After == q);
                if (inside && here.Count > 1)
                {
                    var a = l.Points[q]; float Far(More p) { var d = p.At - a; return Shapes.Dot(d, d); }
                    Shapes.Sort(here, (x, y) => Far(x) < Far(y));
                }
                foreach (var p in here)
                {
                    bool own = !double.IsNaN(p.Z); double height = p.Z;
                    if (own) { if (pts.Count > 0 && (double)D(p.At, l.Points[0]) + D(p.At, l.Points[n - 1]) < 0.1) continue; }
                    else { int r = Math.Min(q + 1, n - 1); height = Shapes.Lerp(l.Z[q], l.Z[r], D(l.Points[q], p.At) / Math.Max((double)D(l.Points[q], l.Points[r]), 0.01)); }
                    Add(p.At, height);
                    if (own) break;
                }
            }
            if (pts.Count > 1) { l.Points = pts; l.Z = zs; l.Box = Box.Of(pts); }
        }

        // ------------------------------------------------------------ joints

        /// Numbers the points of all lines: the same place and about the same height is the same joint.
        void Number()
        {
            at.Clear(); z.Clear(); count.Clear(); where.Clear(); from.Clear(); to.Clear(); length.Clear(); steep.Clear();
            foreach (var l in Lines)
            {
                var node = new List<int>(l.Points.Count);
                for (int q = 0; q < l.Points.Count; q++) node.Add(JointAt(l.Points[q], l.Z[q]));
                l.Node = node;
                for (int q = 0; q < node.Count - 1; q++)
                {
                    if (node[q] == node[q + 1]) continue;
                    double far = Math.Max((double)D(l.Points[q], l.Points[q + 1]), 0.02);
                    from.Add(node[q]); to.Add(node[q + 1]); length.Add((float)far);
                    steep.Add((float)(l.Stairs ? Shapes.Clamp(Math.Abs((double)l.Z[q + 1] - l.Z[q]) / far, StairSlope, 0.85) : Slope));
                    count[node[q]]++; count[node[q + 1]]++;
                }
            }
        }

        int JointAt(Vector2 p, float height)
        {
            var cell = new Vector2Int((int)Math.Floor(p.x * 5f), (int)Math.Floor(p.y * 5f));
            for (int y = cell.y - 1; y <= cell.y + 1; y++)
            for (int x = cell.x - 1; x <= cell.x + 1; x++)
                if (where.TryGetValue(new Vector2Int(x, y), out var l))
                    foreach (int n in l) if (D(at[n], p) < 0.12 && Math.Abs((double)z[n] - height) < Same) { z[n] = Math.Max(z[n], height); return n; }
            at.Add(p); z.Add(height); count.Add(0);
            if (!where.TryGetValue(cell, out var own)) where[cell] = own = new List<int>();
            own.Add(at.Count - 1);
            return at.Count - 1;
        }

        /// Where three or more ways meet and where it turns sharply, the walk is level as far as its width goes: a point there on each of them.
        void Landings()
        {
            var wide = new Dictionary<int, double>(); var order = new List<int>();
            void Widen(int n, double half) { if (wide.TryGetValue(n, out double had)) wide[n] = Math.Max(had, half); else { wide[n] = Math.Max(0, half); order.Add(n); } }
            foreach (var l in Lines)
            {
                foreach (int n in l.Node) if (count[n] > 2) Widen(n, l.Half);
                for (int q = 1; q < l.Points.Count - 1; q++)
                    if (Shapes.Dot(Shapes.Unit(l.Points[q] - l.Points[q - 1]), Shapes.Unit(l.Points[q + 1] - l.Points[q])) <= BoardwalkMesh.Sharp) Widen(l.Node[q], l.Half);
            }
            if (order.Count == 0) return;
            foreach (var l in Lines)
            {
                var more = new List<More>();
                for (int q = 0; q < l.Node.Count; q++)
                {
                    if (!wide.TryGetValue(l.Node[q], out double half)) continue;
                    for (int step = -1; step <= 1; step += 2)
                    {
                        double left = half + 0.15; int i = q;
                        while (i + step >= 0 && i + step < l.Points.Count)
                        {
                            double far = D(l.Points[i], l.Points[i + step]);
                            if (far > left + 0.05) { more.Add(new More { After = step > 0 ? i : i - 1, At = Shapes.Lerp(l.Points[i], l.Points[i + step], left / far), Z = double.NaN }); break; }
                            left -= far; i += step;
                            if (left < 0.05) break;
                        }
                    }
                }
                if (more.Count > 0) Insert(l, more);
            }
            level = order.ConvertAll(n => (at[n], (double)z[n], wide[n]));
        }

        // ------------------------------------------------------------ heights

        static float[] Filled(int n, float x) { var o = new float[n]; for (int k = 0; k < n; k++) o[k] = x; return o; }

        void Solve()
        {
            int cnt = at.Count;
            float[] free = Filled(cnt, float.NegativeInfinity), hard = Filled(cnt, float.NegativeInfinity);       // what it has to stay above; as something passes below
            float[] cap = Filled(cnt, NoneF), fix = Filled(cnt, NoneF), goal = Filled(cnt, NoneF);                // below a bridge; infinite: not; where a way goes on on the ground: its height
            Dig();
            foreach (var l in Lines) Look(l, free, hard, cap);
            Ends(goal, fix);
            // Level where ways meet.
            for (int e = 0; e < from.Count; e++)
                foreach (var w in level)
                    if (Math.Abs((double)at[from[e]].x - w.at.x) < 8 && D(at[from[e]], w.at) < w.wide + 0.2 && D(at[to[e]], w.at) < w.wide + 0.2 && Math.Abs(z[from[e]] - w.z) < Same) { steep[e] = 0.001f; break; }
            Couple();                                  // walks that lie partly on each other
            // Lower towards places on the ground,
            var hi = (float[])goal.Clone(); Relax(hi, 1, true);
            var near = new float[cnt]; for (int n = 0; n < cnt; n++) near[n] = goal[n] < NoneF ? 0 : NoneF;
            RelaxFar(near);
            var lo = new float[cnt];
            for (int n = 0; n < cnt; n++)
            {
                if (fix[n] < NoneF) lo[n] = fix[n];
                else if (goal[n] < NoneF) lo[n] = Math.Max(goal[n], hard[n]);
                else
                {
                    lo[n] = (float)Math.Max(Math.Max(free[n] - Math.Max(OverGround - 0.02 - near[n] * 0.03, 0), Math.Min(z[n], hi[n])), hard[n]);
                    lo[n] = (float)Math.Max(Math.Min(lo[n], cap[n]), cap[n] < NoneF ? free[n] - OverGround : double.NegativeInfinity);
                }
            }
            // ... and never steeper than it may be.
            var o = (float[])lo.Clone(); Relax(o, 1, false);
            for (int turn = 0; turn < 10; turn++)
            {
                float[] sum = new float[cnt], weight = new float[cnt];
                for (int e = 0; e < from.Count; e++)
                {
                    double w = steep[e] > 0.01 ? 1 / Math.Max((double)length[e], 0.3) : 60; int a = from[e], b = to[e];
                    sum[a] = (float)(sum[a] + o[b] * w); sum[b] = (float)(sum[b] + o[a] * w); weight[a] = (float)(weight[a] + w); weight[b] = (float)(weight[b] + w);
                }
                for (int n = 0; n < cnt; n++) if (fix[n] == NoneF && goal[n] == NoneF && weight[n] > 0) o[n] = (float)Math.Max(lo[n], Shapes.Lerp(o[n], (double)sum[n] / weight[n], 0.6));
            }
            var most = (float[])fix.Clone(); Relax(most, 2, true);
            for (int n = 0; n < cnt; n++) o[n] = fix[n] < NoneF ? fix[n] : Math.Min(o[n], most[n]);
            z = new List<float>(o);
            foreach (var l in Lines) for (int q = 0; q < l.Node.Count; q++) l.Z[q] = z[l.Node[q]];
            GetDown(goal, fix);
        }

        /// Spreads heights along the lines: up from the lowest (`low`) or down from the highest, at most `times` as steep as allowed.
        void Relax(float[] h, double times, bool low)
        {
            int all = from.Count;
            for (int turn = 0; turn < 40; turn++)
            {
                bool moved = false;
                for (int k = 0; k < all * 2; k++)
                {
                    int e = k < all ? k : 2 * all - 1 - k, a = from[e], b = to[e]; double by = (double)length[e] * steep[e] * times;
                    if (low)
                    {
                        if (h[a] + by < h[b] - 0.001) { h[b] = (float)(h[a] + by); moved = true; }
                        else if (h[b] + by < h[a] - 0.001) { h[a] = (float)(h[b] + by); moved = true; }
                    }
                    else if (h[a] - by > h[b] + 0.001) { h[b] = (float)(h[a] - by); moved = true; }
                    else if (h[b] - by > h[a] + 0.001) { h[a] = (float)(h[b] - by); moved = true; }
                }
                if (!moved) return;
            }
        }

        void RelaxFar(float[] h)
        {
            int all = from.Count;
            for (int turn = 0; turn < 4; turn++)
                for (int k = 0; k < all * 2; k++)
                {
                    int e = k < all ? k : 2 * all - 1 - k, a = from[e], b = to[e];
                    h[b] = (float)Math.Min(h[b], (double)h[a] + length[e]); h[a] = (float)Math.Min(h[a], (double)h[b] + length[e]);
                }
        }

        /// Where a walk goes below a bridge and the bank comes up too far: the ground is lowered, so that one can walk upright.
        void Dig()
        {
            float side = t.Step; int n = t.N; float[] h = t.Heights; var down = new Dictionary<int, double>();
            foreach (var l in Lines)
            {
                if (l.Stairs) continue;
                var box = l.Box.Grow(l.Half + 1);
                foreach (var o in ways)
                {
                    if (!o.Bridge || o.Kind == BridgeEnds.Kind.Walk || !o.Box.Grow(o.Half).Meets(box)) continue;
                    var wide = o.Box.Grow(o.Half + 1);
                    for (int q = 0; q < l.Points.Count; q++)
                    {
                        var p = l.Points[q];
                        if (!wide.Has(p)) continue;
                        var on = BridgeEnds.Nearest(o.Points, p); double deck = Shapes.Lerp(o.Z[on.Q], o.Z[on.Q + 1], on.F);
                        if (on.D > o.Half + 1 || deck - l.Z[q] < 1.8) continue;
                        double most = deck - (o.Landmark ? 4.6 : 3.0) - OverGround - 0.05;
                        // (Not below the river beside it.)
                        for (int k = 0; k < 17; k++) most = Math.Max(most, waters.Level(p + Turn(Math.PI * 2 * k / 8.0) * (k == 16 ? 0f : k < 8 ? 5f : 12f)) + OverWater);
                        int cx = (int)Math.Floor(p.x / side), cy = (int)Math.Floor(p.y / side);
                        for (int y = cy; y < cy + 2; y++)
                        for (int x = cx; x < cx + 2; x++)
                        {
                            int i = y * (n + 1) + x;
                            if (x > 0 && y > 0 && x < n && y < n && h[i] > most && h[i] < most + 2.5) down[i] = down.TryGetValue(i, out double had) ? Math.Min(had, most) : most;
                        }
                    }
                }
            }
            foreach (var e in down)
            {
                var p = new Vector2(e.Key % (n + 1), e.Key / (n + 1)) * side; bool free = true;
                foreach (var o in ways)
                {
                    if (!free) break;
                    if (o.Bridge || o.Kind == BridgeEnds.Kind.Walk || !o.Box.Grow(o.Half + 2).Has(p)) continue;
                    // (Right behind the bridge there is a slab.)
                    var on = BridgeEnds.Nearest(o.Points, p);
                    free = on.D > o.Half + 1.5 || Math.Min(D(on.P, o.Points[0]), D(on.P, o.Points[o.Points.Length - 1])) < 3;
                }
                if (free) h[e.Key] = (float)e.Value;
            }
        }

        static readonly Box nearly = new Box(-0.1f, -0.1f, 1000.2f, 1000.2f);

        /// The ground, water and other ways under and over a line.
        void Look(Line l, float[] free, float[] hard, float[] cap)
        {
            var box = l.Box.Grow(l.Half + 12); var others = new List<BridgeEnds.Way>();
            foreach (var o in ways)
                if (o.Box.Grow(o.Half).Meets(box) && o.PartOf == null && !(o.Kind == BridgeEnds.Kind.Walk && o.Points.Length == l.Points.Count && o.Points[0].Equals(l.Points[0]))) others.Add(o);
            int last = l.Points.Count - 1;
            for (int q = 0; q <= last; q++)
            {
                var p = l.Points[q]; int n = l.Node[q];
                if (!nearly.Has(p)) { free[n] = Math.Max(free[n], l.Z[q]); continue; }          // (the other tile knows)
                var way = Shapes.Unit(l.Points[Math.Min(q + 1, last)] - l.Points[Math.Max(q - 1, 0)]); var side = new Vector2(-way.y, way.x) * (float)l.Half * 0.85f;
                double ground = H(p), top = ground;
                if (!AtEdge(p)) top = Math.Max(ground, Math.Max(H(p + side), H(p - side)));
                double here = top + (l.Ground ? OnGround : OverGround);
                if (l.Stairs) here = Math.Max(here, Floor(p, 1.7));
                double water = waters.Level(p);
                if (water > ground) here = Math.Max(here, water + OverWater);
                free[n] = (float)Math.Max(free[n], here);
                foreach (var o in others)
                {
                    if (!o.Box.Grow(o.Half + l.Half + 1).Has(p)) continue;
                    var on = BridgeEnds.Nearest(o.Points, p);
                    if (on.D > o.Half + l.Half + 1) continue;
                    double over = l.Z[q] - Shapes.Lerp(o.Z[on.Q], o.Z[on.Q + 1], on.F);
                    if (over > 1.8 && over < 20 && !l.Stairs) hard[n] = Math.Max(hard[n], l.Z[q]);
                    else if (over < -1.8 && o.Bridge) cap[n] = (float)Math.Min(cap[n], l.Z[q] - over - (o.Landmark ? 4.6 : o.Kind == BridgeEnds.Kind.Walk ? 2.4 : 3.0));   // (its girders)
                }
            }
        }

        static bool AtEdge(Vector2 p) => p.x < 0.02 || p.y < 0.02 || p.x > Tile - 0.02 || p.y > Tile - 0.02;

        /// Where the walks go over into something else.
        void Ends(float[] goal, float[] fix)
        {
            var ground = new Dictionary<Vector2Int, float>(); var decks = new List<BridgeEnds.Way>();       // places of the ways on the ground
            foreach (var w in ways)
            {
                if (w.Kind == BridgeEnds.Kind.Road && w.Bridge) decks.Add(w);
                else if (!w.Bridge && w.Class != "steps")
                    for (int q = 0; q < w.Points.Length; q++) { var key = BridgeEnds.Key(w.Points[q]); ground[key] = ground.TryGetValue(key, out float had) ? Math.Max(had, w.Z[q]) : w.Z[q]; }
            }
            for (int n = 0; n < at.Count; n++)
            {
                var p = at[n];
                if (!nearly.Has(p)) { fix[n] = z[n]; continue; }
                double here = H(p);
                if (AtEdge(p))
                {
                    double water = waters.Level(Clamp(p, 0.1f, 999.9f));
                    fix[n] = (float)Math.Max(z[n], water > here ? water + OverWater : here + OnGround);
                    continue;
                }
                if (ground.TryGetValue(BridgeEnds.Key(p), out float g) && g > z[n] - 1.6)                    // (else it passes below)
                {
                    if (waters.Level(p) < here + 0.2) goal[n] = (float)Floor(p);
                    continue;
                }
                if (count[n] != 1) continue;
                // The end of a line: at the deck of a road bridge, or on land.
                bool onDeck = false;
                foreach (var w in decks)
                {
                    double wide = Math.Max(Math.Max(w.Left != null ? w.Left[0] : w.Half, w.Right != null ? w.Right[0] : w.Half), w.Half);
                    if (!w.Box.Grow(wide + 1.5).Has(p)) continue;
                    var on = BridgeEnds.Nearest(w.Points, p); double dz = Shapes.Lerp(w.Z[on.Q], w.Z[on.Q + 1], on.F);
                    if (!(on.D < wide + 1.2) || !(Math.Abs(dz - z[n]) < 1.6)) continue;
                    fix[n] = (float)(dz + (on.D > w.Half ? RoadMesh.CurbHeight : 0)); open.Add(BridgeEnds.Key(p)); onDeck = true;
                    break;
                }
                if (!onDeck && z[n] - here < 1.3 && waters.Level(p) < here) goal[n] = (float)(here + OnGround);
            }
            foreach (var l in Lines)
                if (l.Ground)
                    foreach (int n in new[] { l.Node[0], l.Node[l.Node.Count - 1] })
                        if (count[n] == 1 || goal[n] < NoneF) goal[n] = (float)Math.Max(Floor(at[n]), waters.Level(at[n]) + OverWater * 0.6);
        }

        List<(BridgeEnds.Deck deck, double half, Box box)> slabs;

        /// What one steps onto from the end of a walk: the ground, or the slab a street behind a bridge lies on.
        double Floor(Vector2 p, double more = 0.3)
        {
            if (slabs == null)
            {
                slabs = new List<(BridgeEnds.Deck, double, Box)>();
                foreach (var r in map.Roads)
                    if ((r.Slab || r.Before != null || r.After != null) && !BridgeEnds.IsFoot(r.Class)) { var d = BridgeEnds.DeckOf(r); slabs.Add((d, r.Width * 0.5, Box.Of(d.Points).Grow(12))); }
            }
            double here = H(p), o = here + OnGround;
            foreach (var (d, half, box) in slabs)
            {
                if (!box.Has(p)) continue;
                var on = BridgeEnds.Nearest(d.Points, p); double top = Shapes.Lerp(d.Z[on.Q], d.Z[on.Q + 1], on.F) + (on.D > half ? RoadMesh.CurbHeight : 0);
                if (on.D < Math.Max(d.Left[on.Q], d.Right[on.Q]) + more && Math.Abs(top - here) < (more < 1 ? 1.2 : 2.5)) o = Math.Max(o, top);
            }
            return o;
        }

        /// Points of different lines side by side on one deck go up and down together.
        void Couple()
        {
            for (int a = 0; a < Lines.Count; a++)
                for (int b = a + 1; b < Lines.Count; b++)
                {
                    Line la = Lines[a], lb = Lines[b];
                    if (la.Stairs || lb.Stairs || !la.Box.Grow(lb.Half).Meets(lb.Box.Grow(la.Half))) continue;
                    double near = (la.Half + lb.Half) * 0.8; var box = lb.Box.Grow(near);
                    for (int q = 0; q < la.Node.Count; q++)
                    {
                        if (!box.Has(la.Points[q])) continue;
                        var on = BridgeEnds.Nearest(lb.Points, la.Points[q]);
                        if (on.D > near) continue;
                        int own = la.Node[q], other = lb.Node[on.Q + (on.F > 0.5 ? 1 : 0)];
                        if (other == own || !(Math.Abs((double)z[other] - z[own]) < Same)) continue;
                        from.Add(own); to.Add(other); length.Add((float)Math.Max((double)D(at[other], at[own]), 0.05)); steep.Add(0.02f);
                    }
                }
        }

        // ------------------------------------------------------------ down to the ground

        sealed class Street { public Vector2[] Points; public Box Box; public double Half; public bool Has(Vector2 p) => Box.Has(p) && BridgeEnds.Nearest(Points, p).D < Half; }

        /// Ends that are still too high: the walk goes on along the path, or gets stairs.
        void GetDown(float[] goal, float[] fix)
        {
            var streets = new List<Street>();
            foreach (var w in ways) if (w.Kind == BridgeEnds.Kind.Road && !w.Bridge) streets.Add(new Street { Points = w.Points, Box = w.Box.Grow(w.Half + 0.3), Half = w.Half + 0.3 });
            for (int n = 0; n < at.Count; n++)
            {
                double ground = H(InTile(at[n])), up = z[n] - Floor(InTile(at[n]));
                if (count[n] == 1 && goal[n] == NoneF && fix[n] == NoneF || count[n] == 1 && AtEdge(at[n]))
                {
                    if (up > 0.5 && up < 14 && NeedsWay(n, goal, fix)) Flight(n, streets);
                    continue;
                }
                if (up < 0.12 || goal[n] == NoneF && !AtEdge(at[n]) || waters.Level(at[n]) > ground) continue;
                bool some = false;
                foreach (var r in map.Roads.ToArray())
                {
                    if (r.Bridge || !BridgeEnds.IsFoot(r.Class) || r.Class == "steps" || r.Class == "crosswalk") continue;
                    int i = Array.FindIndex(r.Points, p => Math.Abs((double)p.x - at[n].x) < 0.13 && Math.Abs((double)p.y - at[n].y) < 0.13), last = r.Points.Length - 1;
                    if (i < 0) continue;
                    if (i > 0 && i < last)
                    {
                        // It passes here: two paths from now on.
                        var other = r.Copy(); other.Points = r.Points.Skip(i).ToArray(); other.Z = r.Z.Skip(i).ToArray();
                        r.Points = r.Points.Take(i + 1).ToArray(); r.Z = r.Z.Take(i + 1).ToArray();
                        map.Roads.Add(other);
                        some |= Along(other, 0, n, streets); some |= Along(r, 1, n, streets);
                    }
                    else some |= Along(r, i == 0 ? 0 : 1, n, streets);
                }
                if (!some && !AtEdge(at[n])) StairsAt(n, ground + OnGround);
            }
        }

        static bool EndsAt(Line l, int n) => l.Own && l.Node.Count > 0 && (l.Node[0] == n || l.Node[l.Node.Count - 1] == n);

        /// A lone end high above dry land: does a path go on below it, or is there no other way up to this walk? (Else it is a place to look
        /// out from.)
        bool NeedsWay(int n, float[] goal, float[] fix)
        {
            var p = at[n];
            if (!new Box(2, 2, 996, 996).Has(p) || open.Contains(BridgeEnds.Key(p)) || waters.Level(p) > H(p) || !Lines.Any(l => EndsAt(l, n))) return false;
            foreach (var w in ways)
                if (w.Kind == BridgeEnds.Kind.Walk && !w.Bridge && w.Class != "steps" && w.Box.Grow(1).Has(p) && BridgeEnds.Nearest(w.Points, p).D < 1) return true;
            var seen = new HashSet<int> { n }; var next = new Stack<int>(); next.Push(n);
            while (next.Count > 0)
            {
                int a = next.Pop();
                if (a != n && (goal[a] < NoneF || fix[a] < NoneF || z[a] - H(InTile(at[a])) < 0.5 && waters.Level(at[a]) < z[a] - 0.5)) return false;
                for (int e = 0; e < from.Count; e++)
                {
                    int b = from[e] == a ? to[e] : to[e] == a ? from[e] : -1;
                    if (b >= 0 && seen.Add(b)) next.Push(b);
                }
            }
            return true;
        }

        BuildingGrid occ;

        /// A road for a piece that isn't on the map, and its line.
        void New(string cls, double wide, double half, List<Vector2> pts, List<float> zs, bool stairs)
        {
            var piece = new Road { Class = cls, Width = wide, Bridge = true, Name = "", Points = Array.Empty<Vector2>(), Z = Array.Empty<double>() };
            map.Roads.Add(piece);
            Lines.Add(new Line { Class = cls, Half = half, Points = pts, Z = zs, Own = true, Road = piece, Stairs = stairs, Box = Box.Of(pts), Down = true });
        }

        /// Stairs from a lone end down to the ground: straight on, or to the side where a street, a building or water is in the way.
        void Flight(int n, List<Street> streets)
        {
            var l = Lines.Find(o => EndsAt(o, n)); var p = at[n]; bool first = l.Node[0] == n;
            var way = Shapes.Unit(p - l.Points[first ? 1 : l.Points.Count - 2]); double half = Math.Min(l.Half, 1.5), flat = l.Half + 0.15;
            occ ??= new BuildingGrid(map.Buildings);
            var here = new Box { At = p }.Grow(34); var beside = new List<Vector2[]>();
            if (houses != null) foreach (var b in houses()) if (Box.Of(b.Ring).Grow(1).Meets(here)) beside.Add(b.Ring);
            if (occ.InsideOther(p + way * 0.5f, -1)) return;                                                // (it leads into a building)
            var inner = new Box(0.6f, 0.6f, 998.8f, 998.8f);
            foreach (double turn in new[] { 0.0, 90, -90, 45, -45 })
            {
                double angle = (float)(turn * (Math.PI / 180)); float sine = (float)Math.Sin(angle), cos = (float)Math.Cos(angle);
                var d = new Vector2((float)((float)(way.x * cos) - (float)(way.y * sine)), (float)((float)(way.x * sine) + (float)(way.y * cos))); var side = new Vector2(-d.y, d.x) * (float)(half + 0.3);
                double s = 0.5; bool free = true, down = false;
                while (free && !down && s < 32)
                {
                    var c = p + d * (float)s;
                    foreach (var q in new[] { c - side, c, c + side })
                        if (!inner.Has(q) || waters.Level(q) > H(q) || occ.InsideOther(q, -1) || beside.Exists(b => Shapes.Inside(q, b)) || streets.Exists(o => o.Has(q))) free = false;
                    down = z[n] - Math.Max(s - flat, 0) * StairSlope <= H(c) + OnGround;
                    s += 0.25;
                }
                if (!free || !down) continue;
                s = Math.Max(s - 0.25, flat + 0.5);
                var pts = new List<Vector2> { p, p + d * (float)flat }; var zs = new List<float> { z[n], z[n] }; double end = Floor(p + d * (float)s);
                int steps = Math.Max((int)Math.Ceiling((s - flat) / 1.5), 1);
                for (int k = 1; k <= steps; k++)
                {
                    var c = p + d * (float)Shapes.Lerp(flat, s, (double)k / steps);
                    pts.Add(c); zs.Add((float)Math.Max(Shapes.Lerp(z[n], end, (double)k / steps), H(c) + OnGround));
                }
                New("steps", half * 2, half, pts, zs, true);
                return;
            }
        }

        /// The walk goes on from joint n along a path that starts (end 0) or ends (1) there. false: no room.
        bool Along(Road r, int end, int n, List<Street> streets)
        {
            var pts = new List<Vector2>(r.Points);
            if (end == 1) pts.Reverse();
            double room = 0; bool stop = false; var inner = new Box(0.5f, 0.5f, 999, 999);                  // room: how far it can go
            for (int q = 0; q < pts.Count - 1; q++)
            {
                double far = D(pts[q], pts[q + 1]), k = 0;
                while (k < far)
                {
                    var p = Shapes.Lerp(pts[q], pts[q + 1], Math.Min((k + 1) / far, 1));
                    if (!inner.Has(p) || waters.Level(p) > H(p) || streets.Exists(s => s.Has(p))) { stop = true; break; }
                    k++;
                    room += Math.Min(1, far - k + 1);
                }
                if (stop || room > 70) break;
            }
            if (room < Math.Min((z[n] - H(at[n])) * 1.2, 1.5)) return false;
            double Land(double steepness)
            {
                for (double s = 0.25; s < room; s += 0.25) if (z[n] - steepness * s <= H(Place(pts, s)) + OnGround) return s;
                return None;
            }
            double slope = DownSlope, reach = Land(slope);
            while (reach == None && slope < 0.17) { slope += 0.02; reach = Land(slope); }
            bool stairs = reach == None;
            if (stairs) { reach = Land(0.55); if (reach == None) reach = room; }
            double endZ = Floor(Place(pts, reach)); var line = new List<Vector2> { at[n] }; var zs = new List<float> { z[n] }; int steps = Math.Max((int)Math.Ceiling(reach / 1.5), 1);
            for (int k = 1; k <= steps; k++)
            {
                var p = Place(pts, reach * k / steps);
                line.Add(p); zs.Add((float)Math.Max(Shapes.Lerp(z[n], endZ, (double)k / steps), H(p) + OnGround));
            }
            New(stairs ? "steps" : r.Class, r.Width, Shapes.Clamp(r.Width * 0.5, 0.6, 6), line, zs, stairs);
            // What is left of the path.
            var rest = new List<(Vector2 p, double z)>(); double gone = 0; bool started = false;
            for (int q = 0; q < pts.Count; q++)
            {
                if (q > 0) gone += D(pts[q - 1], pts[q]);
                if (!(gone > reach + 0.05)) continue;
                if (!started) { started = true; rest.Add((line[line.Count - 1], endZ)); }
                rest.Add((pts[q], H(InTile(pts[q]))));
            }
            if (rest.Count < 2) { map.Roads.Remove(r); return true; }
            if (end == 1) rest.Reverse();
            r.Points = rest.Select(e => e.p).ToArray(); r.Z = rest.Select(e => e.z).ToArray();
            return true;
        }

        static Vector2 Place(List<Vector2> pts, double s)
        {
            for (int q = 0; q < pts.Count - 1; q++)
            {
                double far = D(pts[q], pts[q + 1]);
                if (s <= far) return Shapes.Lerp(pts[q], pts[q + 1], s / Math.Max(far, 1e-4));
                s -= far;
            }
            return pts[pts.Count - 1];
        }

        /// No path to go down on: the last metres of the lines that end at n become stairs.
        void StairsAt(int n, double down)
        {
            foreach (var l in Lines.ToArray())
            {
                if (!l.Own || l.Stairs || l.Node.Count == 0) continue;
                for (int end = 0; end < 2; end++)
                {
                    int last = l.Node.Count - 1, start = end == 0 ? 0 : last, step = end == 0 ? 1 : -1, q = start;
                    if (l.Node[start] != n) continue;
                    double need = (z[n] - down) / 0.55, s = 0;
                    while (s < need && q + step >= 0 && q + step <= last) { s += D(l.Points[q], l.Points[q + step]); q += step; }
                    if (q + step < 0 || q + step > last)
                    {
                        // All of it.
                        double up = l.Z[q], by = 0;
                        for (int k = 1; k <= last; k++)
                        {
                            int i = q - step * k;
                            by += D(l.Points[i], l.Points[i + step]);
                            l.Z[i] = (float)Math.Max(Shapes.Lerp(up, down, by / s), waters.Level(l.Points[i]) + 0.12);
                        }
                        l.Stairs = true; l.Class = l.Road.Class = "steps";
                        continue;
                    }
                    int a = Math.Min(q, start), b = Math.Max(q, start); var pts = l.Points.GetRange(a, b - a + 1); var zs = l.Z.GetRange(a, b - a + 1); double gone = 0;
                    for (int k = 0; k < pts.Count; k++)
                    {
                        int i = end == 0 ? k : pts.Count - 1 - k;
                        if (k > 0) gone += D(pts[i], pts[i - step]);
                        zs[i] = (float)Math.Max(Shapes.Lerp(down, l.Z[q], gone / s), waters.Level(pts[i]) + 0.12);
                    }
                    New("steps", l.Half * 2, l.Half, pts, zs, true);
                    int keep = end == 0 ? q : 0, many = end == 0 ? l.Points.Count - q : q + 1;
                    l.Points = l.Points.GetRange(keep, many); l.Z = l.Z.GetRange(keep, many); l.Node = l.Node.GetRange(keep, many);
                }
            }
        }

        // ------------------------------------------------------------ and back into the tile

        void Write()
        {
            foreach (var l in Lines)
            {
                l.Ends[0] = open.Contains(BridgeEnds.Key(l.Points[0])); l.Ends[1] = open.Contains(BridgeEnds.Key(l.Points[l.Points.Count - 1]));
                foreach (int n in l.Node) if (count[n] > 2) l.Joints.Add(n);
                if (!l.Own) continue;
                var r = l.Road;
                r.Points = l.Points.ToArray(); r.Z = l.Z.Select(x => (double)x).ToArray(); r.Bridge = r.Boards = true;
                r.LeftRails = r.RightRails = null; r.Piers = Array.Empty<int>(); r.Sidewalks = false; r.Before = r.After = null; r.Left = r.Right = null;
            }
        }

        double Luck(Vector2 p) => (Hashes.Of(Shapes.Round(p.x + t.Key.x * Tile), Shapes.Round((t.Key.y + 1) * Tile - p.y), 77) & 0xffff) / 65536.0;

        /// Places beside long walks to sit and look, and wide ends over the water.
        void PlaceBays()
        {
            var ends = new List<Vector2>(); var inside = new Box(12, 12, 976, 976);
            for (int n = 0; n < at.Count; n++) if (count[n] == 1 && waters.Level(at[n]) > H(InTile(at[n]))) ends.Add(at[n]);
            foreach (var l in Lines)
            {
                if (!l.Own || l.Stairs || l.Down || l.Half < 0.7 || l.Half > 2.6) continue;
                var pts = l.Points; int last = pts.Count - 1; double all = 0;
                for (int q = 0; q < last; q++) all += D(pts[q], pts[q + 1]);
                if (all > 12)
                    for (int end = 0; end < 2; end++)
                    {
                        int q = end == 0 ? 0 : last; var p = pts[q];
                        if (l.Node.Count != pts.Count || count[l.Node[q]] != 1 || !ends.Exists(e => e.Equals(p)) || !inside.Has(p) || ends.FindAll(o => D(o, p) < 30).Count > 1) continue;
                        var way = Shapes.Unit(p - pts[end == 0 ? 1 : last - 1]);
                        var bay = new Bay { P = p - way * 1.5f, Way = new Vector2(-way.y, way.x), Out = way, Z = l.Z[q], Size = new Vector2((float)(l.Half * 2 + 2.6), 3.2f), End = true };
                        if (Room(bay, l)) Bays.Add(bay);
                    }
                if (all < LongWalk) continue;
                double s = 0, next = 18 + 30 * Luck(pts[0]);
                for (int q = 1; q < last; q++)
                {
                    s += D(pts[q - 1], pts[q]);
                    if (s < next || s > all - 12 || q >= l.Node.Count || count[l.Node[q]] != 2 || !inside.Has(pts[q])) continue;
                    var way = Shapes.Unit(pts[q + 1] - pts[q - 1]); bool straight = true;
                    for (int k = Math.Max(q - 2, 0); k < Math.Min(q + 3, last + 1); k++) straight &= Math.Abs(Shapes.Cross(way, pts[k] - pts[q])) < 0.25;
                    double slope = ((double)l.Z[q + 1] - l.Z[q - 1]) / Math.Max((double)D(pts[q + 1], pts[q - 1]), 0.1);
                    if (!straight || Math.Abs(slope) > 0.03) continue;
                    Bay best = null; double most = double.NegativeInfinity;
                    for (int sg = -1; sg <= 1; sg += 2)
                    {
                        var away = new Vector2(-way.y, way.x) * sg; var bay = new Bay { P = pts[q] + away * (float)l.Half, Way = way, Out = away, Z = l.Z[q], Slope = slope, Size = BaySize, In = 0.05 };
                        if (!Room(bay, l)) continue;
                        // Towards the water.
                        double view = Luck(pts[q] * sg) * 0.5;
                        foreach (float far in new[] { 6f, 12f, 25f }) { var o = pts[q] + away * far; if (waters.Level(o) > H(o)) view++; }
                        if (view > most) { most = view; best = bay; }
                    }
                    if (best == null) continue;
                    Bays.Add(best); next = s + BayEvery * (0.8 + 0.5 * Luck(pts[q]));
                }
            }
        }

        static readonly Vector2[] corners = { new Vector2(-0.5f, 0), new Vector2(0, 0), new Vector2(0.5f, 0), new Vector2(-0.5f, 1), new Vector2(0, 1), new Vector2(0.5f, 1), new Vector2(-0.5f, 0.5f), new Vector2(0.5f, 0.5f) };

        /// Room for a bay: nothing in the way, and the ground lower.
        bool Room(Bay b, Line own)
        {
            foreach (var c in corners)
            {
                var p = b.P + b.Way * c.x * b.Size.x + b.Out * c.y * b.Size.y;
                if (H(p) > b.Z - 0.06 || waters.Level(p) > b.Z - 0.3) return false;
            }
            var mid = b.P + b.Out * b.Size.y * 0.5f;
            foreach (var w in ways)
                if (!(w.Own == own.Road && own.Own) && w.Box.Grow(w.Half + 4).Has(mid) && BridgeEnds.Nearest(w.Points, mid).D < w.Half + b.Size.x * 0.5 + 0.6) return false;
            foreach (var o in Bays) if (D(o.P, b.P) < 14) return false;
            foreach (var h in map.Buildings)
            {
                var o = h.Outline;
                if (o.Length < 3 || D(o[0], mid) > 90) continue;
                for (int q = 0; q < o.Length; q++) if (D(Shapes.Nearest(mid, o[q], o[(q + 1) % o.Length]), mid) < b.Size.x * 0.5 + 0.8) return false;
            }
            return true;
        }

        /// Where nothing may grow.
        void FillKeep()
        {
            foreach (var l in Lines) for (int q = 0; q < l.Points.Count - 1; q++) Keep.Enter(l.Points[q], l.Points[q + 1], l.Half + 0.1, FrontYards.OnWalk);
            foreach (var b in Bays) Keep.Enter(b.P - b.Way * b.Size.x * 0.25f, b.P + b.Way * b.Size.x * 0.25f + b.Out * b.Size.y * 0.5f, b.Size.y * 0.6 + 0.3, FrontYards.OnWalk);
        }
    }
}
