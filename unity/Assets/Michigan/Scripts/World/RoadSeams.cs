using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Draws the roads and paths of a tile with clean seams. In the Godot game every road is a ribbon of its own (RoadMesh.Draw does it that
    /// way), which leaves four kinds of faults; this is one of the places where this version is different on purpose (unity/README.md):
    ///   * a road that reaches over the edge of its tile lay as high as the ground at the edge, and the ground of the next tile came up through
    ///     it. Here every tile draws what lies on its own ground, of the roads of its neighbours too;
    ///   * where paths of one height crossed, both were seen in turns. Here they have an order, and the upper one is cut out of the lower one;
    ///   * where two roads meet at an angle a notch was left between their square ends. Here the ends are round there;
    ///   * between roads that part at a flat angle a narrow wedge of grass was left. Here it is asphalt.
    /// Safe on worker threads.
    public sealed class RoadSeams
    {
        public const double Narrow = 0.75;             // gaps up to twice as wide are filled
        const double Under = 0.006, Least = 0.3, Cell = 16;   // Under: how far the lower one goes on under the upper one. Least: m2 of a gap worth filling

        sealed class Strip
        {
            public Road Road; public GroundDrape.Line Line; public double Half, High, Flat, Length; public Color Color; public Vector2 Tex; public bool Path, Own; public int Rank, Id; public Box Box;
            /// Does it lie on top of o?
            public bool Over(Strip o) => Rank != o.Rank ? Rank > o.Rank : Half != o.Half ? Half > o.Half : Own != o.Own ? Own : Length != o.Length ? Length > o.Length : Id < o.Id;
        }
        struct Piece { public Strip Of; public int At; public Vector2[] Ring; public Box Box; }

        readonly List<Strip> strips = new List<Strip>(); readonly List<Piece> pieces = new List<Piece>(); readonly Dictionary<Vector2Int, List<int>> grid = new Dictionary<Vector2Int, List<int>>();
        public int Filled; public double FilledArea;

        public static MeshParts Draw(TileMap map, List<Road> around, GroundDrape ground, StreetEdges edges) => new RoadSeams().Make(map, around, ground, edges);

        static int RankOf(string cls)
        {
            switch (cls) { case "crosswalk": return 5; case "cycleway": return 4; case "pedestrian": return 3; case "path": case "bridleway": return 1; default: return 2; }
        }

        MeshParts Make(TileMap map, List<Road> around, GroundDrape ground, StreetEdges edges)
        {
            var o = new MeshParts(); var near = Box.Tile.Grow(0.01);
            ground.Window = true;
            foreach (bool own in new[] { true, false })
                foreach (var r in own ? map.Roads : around)
                {
                    if (r.IsWater || r.Bridge || r.Drive != null || r.Points.Length < 2) continue;      // (driveways: FrontYards)
                    if (!Box.Of(r.Points).Grow(r.Width * 0.5 + RoadMesh.ShoulderWidth).Meets(near)) continue;
                    var style = RoadStyle.Of(r.Class); double half = r.Width * 0.5, lift = RoadStyle.LiftOf(r); var color = RoadMesh.With(style.Color, RoadMesh.Marks(r, style));
                    var pts = StreetEdges.Simplify(r.Points, 0.06); double length = GroundDrape.Frame(pts).along[pts.Length - 1];
                    if (length < 0.05) continue;
                    double layer = RoadMesh.Layer(lift); float surface = RoadMesh.SurfaceOf(r.Class); var tex = new Vector2((float)layer, (float)(surface + half)); bool path = StreetEdges.IsPath(r.Class);
                    void Add(GroundDrape.Line ln, double high, Color tone, Vector2 t) =>
                        strips.Add(new Strip { Road = r, Line = ln, Half = half, High = high, Flat = lift, Length = length, Color = tone, Tex = t, Path = path, Own = own, Rank = path ? RankOf(r.Class) : 0, Id = strips.Count, Box = Box.Of(ln.Points).Grow(half) });
                    var raised = path ? edges.PathLines(pts, half, lift) : null;
                    if (raised != null)
                    {
                        foreach (var part in raised) Add(part, StreetEdges.PathTop, surface == RoadMesh.Concrete ? RoadMesh.With(StreetEdges.WalkColor, color.a) : color, new Vector2(16, tex.y));
                        continue;
                    }
                    var line = GroundDrape.LineOf(pts);
                    Add(line, lift, color, tex);
                    if (r.Shoulders && !edges.IsTown(pts, r.Class))
                        for (int sign = -1; sign <= 1; sign += 2)
                            ground.Ribbon(o, line, sign * half, sign * (half + RoadMesh.ShoulderWidth), lift - 0.002, -0.01, lift, RoadMesh.Shoulder, new Vector2((float)(layer - 0.5), (float)(RoadMesh.Dirt + RoadMesh.ShoulderWidth)), sign * half);
                }
            Cut();
            var parts = new List<List<Vector2>>(); var seen = new HashSet<int>();
            for (int k = 0; k < pieces.Count; k++)
            {
                var p = pieces[k];
                if (!p.Box.Meets(near)) continue;
                parts.Clear(); parts.Add(new List<Vector2>(p.Ring)); seen.Clear();
                foreach (var cell in Cells(p.Box))
                    if (parts.Count > 0 && grid.TryGetValue(cell, out var list))
                        foreach (int i in list)
                        {
                            var q = pieces[i];
                            if (q.Of == p.Of || !Clash(p.Of, q.Of) || !q.Of.Over(p.Of) || !q.Box.Meets(p.Box) || !seen.Add(i)) continue;
                            TakeOut(parts, q.Ring);
                            if (parts.Count == 0) break;
                        }
                foreach (var part in parts) ground.Piece(o, p.Of.Line, p.At, part, p.Of.Half, p.Of.High, p.Of.Flat, p.Of.Color, p.Of.Tex, p.Of.Road.Begin);
            }
            foreach (var c in edges.Patches) ground.Corner(o, c.Corner, c.Bend, c.Lift, RoadMesh.With(c.Color, 0), new Vector2((float)(RoadMesh.Layer(c.Lift) - 1), RoadMesh.Asphalt + 50));
            Fill(o, ground, edges);
            ground.Window = false;
            RoadMesh.Paintings(o, ground, edges);
            return o;
        }

        /// Would one see now this one, now that one, where they lie on each other?
        static bool Clash(Strip a, Strip b) => a.Path ? b.Path : !b.Path && a.Tex.x == b.Tex.x;

        static IEnumerable<Vector2Int> Cells(Box b)
        {
            Vector2 e = b.End;
            for (int y = (int)Math.Floor(b.At.y / Cell); y <= (int)Math.Floor(e.y / Cell); y++)
            for (int x = (int)Math.Floor(b.At.x / Cell); x <= (int)Math.Floor(e.x / Cell); x++) yield return new Vector2Int(x, y);
        }

        static Vector2Int Spot(Vector2 p) => new Vector2Int((int)Math.Floor(p.x * 2f), (int)Math.Floor(p.y * 2f));

        /// All strips in pieces without inner corners, and round ends where two of a kind meet.
        void Cut()
        {
            var ends = new Dictionary<Vector2Int, List<(Strip of, Vector2 at)>>(); var reach = Box.Tile.Grow(2);
            foreach (var s in strips)
                foreach (int q in new[] { 0, s.Line.Points.Count - 1 })
                {
                    var key = Spot(s.Line.Points[q]);
                    if (!ends.TryGetValue(key, out var l)) ends[key] = l = new List<(Strip, Vector2)>();
                    l.Add((s, s.Line.Points[q]));
                }
            foreach (var s in strips)
            {
                var ln = s.Line; float half = (float)s.Half; int last = ln.Points.Count - 1;
                for (int q = 0; q < last; q++)
                {
                    Vector2 p0 = ln.Points[q], p1 = ln.Points[q + 1], a = ln.Sides[q] * half, b = ln.Sides[q + 1] * half;
                    if (Shapes.Distance(p0, p1) < 0.01) continue;
                    var ring = new[] { p0 - a, p0 + a, p1 + b, p1 - b };
                    if (Round(ring)) Put(s, q, ring, reach);
                    else { Put(s, q, new[] { ring[0], ring[1], ring[2] }, reach); Put(s, q, new[] { ring[0], ring[2], ring[3] }, reach); }
                }
                if (last < 1) continue;
                for (int e = 0; e < 2; e++)
                {
                    var p = ln.Points[e == 0 ? 0 : last]; double wide = 0; var spot = Spot(p);
                    for (int y = -1; y <= 1; y++)
                    for (int x = -1; x <= 1; x++)
                        if (ends.TryGetValue(spot + new Vector2Int(x, y), out var l))
                            foreach (var (other, at) in l) if (other != s && other.Path == s.Path && Shapes.Distance(at, p) < 0.3) wide = Math.Max(wide, other.Half);
                    if (wide == 0) continue;
                    var d = Shapes.Unit(e == 0 ? ln.Points[0] - ln.Points[1] : ln.Points[last] - ln.Points[last - 1]); var side = new Vector2(-d.y, d.x); double r = Math.Min(wide, s.Half); var ring = new Vector2[8];
                    for (int k = 0; k < 8; k++) { double a = Math.PI * k / 7; ring[k] = p + side * (float)(Math.Cos(a) * r) + d * (float)(Math.Sin(a) * r); }
                    Put(s, e == 0 ? 0 : last - 1, ring, reach);
                }
            }
        }

        static bool Round(Vector2[] ring)
        {
            int left = 0, right = 0, n = ring.Length;
            for (int k = 0; k < n; k++) { float c = Shapes.Cross(ring[(k + 1) % n] - ring[k], ring[(k + 2) % n] - ring[(k + 1) % n]); if (c > 1e-7f) left++; else if (c < -1e-7f) right++; }
            return left == 0 || right == 0;
        }

        void Put(Strip s, int at, Vector2[] ring, Box reach)
        {
            double area = Shapes.Area(ring); var box = Box.Of(ring);
            if (Math.Abs(area) < 1e-4 || !box.Meets(reach)) return;
            if (area < 0) Array.Reverse(ring);
            int id = pieces.Count; pieces.Add(new Piece { Of = s, At = at, Ring = ring, Box = box });
            foreach (var c in Cells(box)) { if (!grid.TryGetValue(c, out var l)) grid[c] = l = new List<int>(); l.Add(id); }
        }

        static double AreaOf(List<Vector2> ring) => ring.Count < 3 ? 0 : Math.Abs(Shapes.Area(ring));

        /// Takes `ring`, a little smaller than it is, out of convex pieces. What is left is convex again.
        internal static void TakeOut(List<List<Vector2>> parts, Vector2[] ring)
        {
            int n = ring.Length, many = parts.Count; var outward = new Vector2[n]; var limit = new double[n];
            for (int k = 0; k < n; k++) { var d = Shapes.Unit(ring[(k + 1) % n] - ring[k]); outward[k] = new Vector2(d.y, -d.x); limit[k] = Shapes.Dot(ring[k], outward[k]) - Under; }
            var to = new List<Vector2>(); var rest = new List<Vector2>();
            for (int i = many - 1; i >= 0; i--)
            {
                // Does it touch this one at all?
                rest.Clear(); rest.AddRange(parts[i]);
                for (int k = 0; k < n && rest.Count > 2; k++) { GroundDrape.Clip(rest, to, outward[k], limit[k], 1); (rest, to) = (to, rest); }
                if (AreaOf(rest) < 1e-4) continue;
                rest.Clear(); rest.AddRange(parts[i]); parts.RemoveAt(i);
                for (int k = 0; k < n && rest.Count > 2; k++)
                {
                    var away = new List<Vector2>(); GroundDrape.Clip(rest, away, outward[k], limit[k], -1);
                    if (AreaOf(away) > 1e-4) parts.Add(away);
                    GroundDrape.Clip(rest, to, outward[k], limit[k], 1); (rest, to) = (to, rest);
                }
            }
        }

        // ------------------------------------------------------------ narrow gaps

        /// Does a road come back to itself in a hairpin?
        static bool Turned(Piece a, Piece b)
        {
            if (a.At == b.At) return false;
            var l = a.Of.Line.Points;
            return Shapes.Dot(Shapes.Unit(l[a.At + 1] - l[a.At]), Shapes.Unit(l[b.At + 1] - l[b.At])) < 0.3f;
        }

        static bool Hard(Strip s) => !s.Path && s.Road.Class != "rail" && RoadMesh.SurfaceOf(s.Road.Class) == RoadMesh.Asphalt;

        void Fill(MeshParts o, GroundDrape ground, StreetEdges edges)
        {
            // Only where two roads are close to each other.
            var use = new List<Vector2[]>();
            foreach (var p in pieces)
            {
                if (!Hard(p.Of)) continue;
                var box = p.Box.Grow(Narrow * 2); bool two = false;
                foreach (var c in Cells(box)) if (!two && grid.TryGetValue(c, out var l)) foreach (int i in l) if ((pieces[i].Of != p.Of || Turned(pieces[i], p)) && Hard(pieces[i].Of) && pieces[i].Box.Meets(box)) { two = true; break; }
                if (two) use.Add(p.Ring);
            }
            if (use.Count < 2) return;
            foreach (var gap in Shapes.Gaps(use, Narrow))
            {
                double area = Math.Abs(Shapes.Area(gap));
                if (area < Least) continue;
                var mid = Vector2.zero; foreach (var p in gap) mid += p / gap.Length;
                if (edges.Medians.Exists(m => Shapes.Inside(mid, m)) || edges.Islands.Exists(i => Shapes.Inside(mid, i.Ring)) || Median(gap)) continue;
                Strip best = null; double least = double.PositiveInfinity;
                foreach (var (s, d, _) in Beside(mid)) if (d < least) { least = d; best = s; }
                if (best == null) continue;
                Filled++; FilledArea += area;
                ground.Patch(o, gap, best.Flat - 0.001, RoadMesh.With(best.Color, 0), new Vector2(best.Tex.x - 1, RoadMesh.Asphalt + 50));
            }
        }

        /// The roads beside a place: how far their edges are, and which way the traffic goes (zero: both ways).
        List<(Strip, double, Vector2)> Beside(Vector2 p)
        {
            var o = new List<(Strip, double, Vector2)>(); var done = new HashSet<Strip>();
            foreach (var c in Cells(new Box { At = p }.Grow(3)))
                if (grid.TryGetValue(c, out var l))
                    foreach (int i in l)
                    {
                        var s = pieces[i].Of;
                        if (!Hard(s) || !done.Add(s)) continue;
                        var on = BridgeEnds.Nearest(s.Line.Points, p); var way = Shapes.Unit(s.Line.Points[on.Q + 1] - s.Line.Points[on.Q]) * s.Road.OneWay;
                        if (on.D - s.Half < 3) o.Add((s, on.D - s.Half, way));
                    }
            return o;
        }

        /// Grass between the two sides of a divided road stays.
        bool Median(Vector2[] gap)
        {
            foreach (var p in new[] { gap[0], gap[gap.Length / 2] })
            {
                var l = Beside(p); bool divided = false;
                for (int a = 0; a < l.Count; a++) for (int b = a + 1; b < l.Count; b++) divided |= l[a].Item2 < 1.6 && l[b].Item2 < 1.6 && Shapes.Dot(l[a].Item3, l[b].Item3) < -0.7f;
                if (!divided) return false;
            }
            return true;
        }
    }
}
